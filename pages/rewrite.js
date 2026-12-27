// The rewriting steam-theme does to the stylesheets of Steam's client, for the
// ones its store and community pages load. Both have to give the same result;
// test/run.sh compares them.
const rewriteSteamCss = (() => {
  const RAMP = [[0, 0], [0.235, 0], [0.27, 4], [0.32, 8], [0.385, 14], [0.43, 20], [0.54, 42], [0.657, 64], [0.793, 82], [0.9, 97], [0.93, 100], [1, 100]]
  const HUES = [[18, "red"], [42, "red"], [78, "orange"], [112, "yellow"], [165, "green"], [195, "cyan"], [285, "accent"], [345, "magenta"], [361, "red"]]
  const NAMED = {
    white: "#ffffff", black: "#000000", gray: "#808080", grey: "#808080", red: "#ff0000", green: "#008000", blue: "#0000ff", yellow: "#ffff00", orange: "#ffa500",
    silver: "#c0c0c0", darkgray: "#a9a9a9", lightgray: "#d3d3d3", dimgray: "#696969", dodgerblue: "#1e90ff", wheat: "#f5deb3",
    hotpink: "#ff69b4", pink: "#ffc0cb", darkblue: "#00008b", lightgrey: "#d3d3d3", lightgoldenrodyellow: "#fafad2"
  }
  const ACCENTS = ["accent", "red", "orange", "yellow", "green", "cyan", "magenta"]

  const COLOR = new RegExp(`#[0-9a-fA-F]{3,8}\\b|\\brgba?\\([^()]*\\)|\\bhsla?\\([^()]*\\)|(?<![\\w.#-])(?:${Object.keys(NAMED).join("|")})(?![\\w-])`, "g")
  const OPAQUE = /\\.|\/\*.*?\*\/|"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'|url\([^)"']*\)|@(?:font-face|property)[^{]*\{[^{}]*\}/gs
  const COMMENT = /("(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*')|\/\*[^]*?\*\//g
  const DECLARATION = /(?<=[{;}])(\s*)(-{0,2}[a-zA-Z_][\w-]*)(\s*:\s*)([^;{}]+)(?=[;}])/g
  const SEGMENT = /[{}][^{}]*(?:(?=\{)|(?=\})|$)/g
  const RADIUS = /(?<![\w.%-])(\d*\.?\d+)px\b/g
  const TEXT_COLOR = /[{;]\s*color\s*:\s*(#[0-9a-fA-F]{3,8}|black|white)\s*[;}!]/
  const BACKGROUND = /[{;]\s*background(?:-color|-image)?\s*:([^;}]*)/g
  const FADED = /[{;]\s*opacity\s*:\s*0?\.\d/
  const HOVER = /:hover|\.gpfocus(?![\w-])/
  const HUE_FILL = /(?<!from )var\(--om-[a-z]+-fill,(?:[^()]|\([^()]*\))*\)/g
  const HUE_TEXT = /var\(--om-[a-z]+-text,/g
  const GRAY = /var\(--om-n(\d+),/g
  const GRAY_FILL = /var\(--om-n(\d+),((?:[^()]|\([^()]*\))*\)(?: r g b\/([\d.]+))?)/g
  const GRADIENT = /(?<![\w-])(linear|radial)-gradient\(((?:[^()]|\((?:[^()]|\([^()]*\))*\))*)\)/g
  const DROP_SHADOW = /drop-shadow\((?:[^()]|\([^()]*\))*\)/g
  const BRIGHTNESS = /brightness\((\d*\.?\d+)(%?)\)/g
  const FIELD = /\.(?:_DialogInputContainer|DialogDropDown|DialogTextInputBase)(?![\w-])/
  const BOXLESS = /[{;]\s*background(?:-color)?\s*:\s*(?:0 0|none|unset|transparent|#0000)\s*[;}]/

  const round3 = value => Math.round(value * 1000) / 1000
  const linear = value => value / 255 <= 0.04045 ? value / 255 / 12.92 : ((value / 255 + 0.055) / 1.055) ** 2.4

  const parsed = new Map()
  const parseColor = text => {
    if (!parsed.has(text)) parsed.set(text, readColor(text))
    return parsed.get(text)
  }
  const readColor = text => {
    text = NAMED[text] ?? text
    if (text[0] === "#") {
      let digits = text.slice(1)
      if (digits.length === 3 || digits.length === 4) digits = digits.replace(/./g, "$&$&")
      if (digits.length !== 6 && digits.length !== 8) return null
      const values = digits.match(/../g).map(pair => parseInt(pair, 16))
      return [values[0], values[1], values[2], values.length === 4 ? round3(values[3] / 255) : 1]
    }
    const parts = text.slice(text.indexOf("(") + 1).replace(/\)+$/, "").trim().split(/[\s,/]+/)
    if (parts.length !== 3 && parts.length !== 4) return null
    const number = (part, whole) => part.endsWith("%") ? Number(part.slice(0, -1)) / 100 * whole : Number(part)
    const alpha = parts.length === 4 ? number(parts[3], 1) : 1
    if (text.startsWith("rgb")) {
      const color = [...parts.slice(0, 3).map(part => number(part, 255)), round3(alpha)]
      return color.some(Number.isNaN) ? null : color
    }
    const hue = ((Number(parts[0].replace(/deg$/, "")) % 360) + 360) % 360
    const sat = number(parts[1], 1), light = number(parts[2], 1)
    const span = sat * Math.min(light, 1 - light)
    const channel = n => 255 * (light - span * Math.max(-1, Math.min((n + hue / 30) % 12 - 3, 9 - (n + hue / 30) % 12, 1)))
    const color = [channel(0), channel(8), channel(4), round3(alpha)]
    return color.some(Number.isNaN) ? null : color
  }

  const oklch = (red, green, blue) => {
    const r = linear(red), g = linear(green), b = linear(blue)
    const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    const m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    const s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
    const one = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s
    const two = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s
    return [0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, Math.hypot(one, two), (Math.atan2(two, one) * 180 / Math.PI + 360) % 360]
  }

  const ramp = lightness => {
    for (let i = 1; i < RAMP.length; i++) {
      const [low, start] = RAMP[i - 1], [high, end] = RAMP[i]
      if (lightness <= high) return start + (end - start) * (lightness - low) / (high - low)
    }
    return 100
  }

  // Python rounds halves to even.
  const even = value => Math.abs(value % 1) === 0.5 ? 2 * Math.round(value / 2) : Math.round(value)

  const variable = ([red, green, blue], role) => {
    const [lightness, chroma, hue] = oklch(red, green, blue)
    if (chroma < 0.045 || (lightness < 0.3 && chroma < 0.06) || (lightness > 0.93 && chroma < 0.08)) {
      let step = ramp(lightness)
      if ((role === "text" || role === "icon") && lightness > 0.447) step = Math.max(step, 50)
      if (role === "fill" && step > 24 && step < 50) step = 24
      return `n${even(step / 2) * 2}`
    }
    const name = HUES.find(([limit]) => hue <= limit)[1]
    if (role === "text" || role === "icon") return `${name}-text`
    if (lightness < 0.33) return `${name}-dim`
    if (lightness < 0.45) return `${name}-low`
    return role === "fill" ? `${name}-fill` : name
  }

  const hex = color => "#" + color.slice(0, 3).map(channel => Math.min(255, Math.max(0, even(channel))).toString(16).padStart(2, "0")).join("")

  const recolor = (value, role) => value.replace(COLOR, text => {
    const color = parseColor(text)
    if (!color || color[3] === 0) return text
    const name = variable(color, role)
    let alpha = color[3]
    if (role === "text" && alpha >= 0.2 && alpha < 1 && (name.endsWith("text") || Number(name.slice(1)) >= 50)) alpha = round3(0.6 + (alpha - 0.2) / 2)
    const reference = `var(--om-${name},${color[3] === 1 ? text : hex(color)})`
    return alpha === 1 ? reference : `rgb(from ${reference} r g b/${alpha})`
  })

  const roleOf = prop => {
    if (prop.startsWith("--")) {
      const scale = /^--color-[a-z]+-(\d+)$/.exec(prop)
      if (scale) return Number(scale[1]) > 10 ? "text" : "fill"
      if (prop.endsWith("text-color") || prop.endsWith("placeholder-color")) return "text"
      return /background|-bg|bg-/.test(prop) ? "fill" : "line"
    }
    if (prop.startsWith("background")) return "fill"
    return { color: "text", "-webkit-text-fill-color": "text", fill: "icon" }[prop] ?? "line"
  }

  const flattenGradient = (whole, kind, body) => {
    const colors = (body.replaceAll("transparent", "#0000").match(COLOR) ?? []).map(parseColor)
    if (body.includes("var(") || colors.length < 2 || colors.includes(null)) return whole
    const families = new Set(colors.filter(color => color[3]).map(color => variable(color, "line")).map(name => /^n\d+$/.test(name) ? "n" : name.split("-")[0]))
    const alphas = colors.map(color => color[3])
    const least = Math.min(...alphas), most = Math.max(...alphas)
    const plain = [...families].every(name => name === "n" || name === "accent")
    let pick
    if (least >= 0.7 && families.size === 1) {
      pick = families.has("n")
        ? colors.reduce((best, color) => oklch(...color)[0] < oklch(...best)[0] ? color : best)
        : colors.reduce((best, color) => color[3] > best[3] ? color : best)
    } else if (kind === "radial" && least >= 0.7 && plain) pick = colors.at(-1)
    else if (kind === "radial" && least === 0 && most <= 0.7 && plain) pick = [0, 0, 0, 0]
    else return whole
    const solid = pick[3] === 1 ? hex(pick) : `rgb(${pick[0]} ${pick[1]} ${pick[2]}/${pick[3]})`
    return `linear-gradient(${solid},${solid})`
  }

  const flattenShadow = value => value.split(/,(?![^()]*\))/).filter(shadow => {
    const lengths = shadow.replace(/\([^()]*\)|#\w+/g, "").match(/(?<![\w.#(,])-?\d*\.?\d+(?:px|em|rem)?(?![\w.%])/g) ?? []
    return lengths.length < 2 || lengths.slice(0, 3).every(length => parseFloat(length) === 0)
  }).join(",") || "none"

  const flattenFilter = (value, backdrop, faded) => {
    value = value.replace(DROP_SHADOW, whole => {
      const color = whole.match(COLOR)
      const found = color && parseColor(color[0])
      return found && oklch(...found)[1] < 0.045 ? "" : whole
    })
    if (value.includes("blur(")) {
      if (!backdrop && [...value.matchAll(/blur\((\d*\.?\d+)px\)/g)].some(([, radius]) => Number(radius) >= 10)) {
        value += ` opacity(calc(${faded ? "1 - .85" : ".2 - .05"}*var(--om-light,0)))`
      }
      value = value.replace(BRIGHTNESS, (whole, amount, percent) => {
        const factor = Number(amount) / (percent ? 100 : 1)
        return factor < 1 ? `brightness(max(${factor},var(--om-light,0)))` : whole
      })
    }
    return value.trim() || "none"
  }

  const rewriteDeclaration = (whole, space, prop, colon, value, text, tint, faded, hover) => {
    const lower = prop.toLowerCase()
    if (lower.includes("mask") || value.includes("--colorpicker") || (value.includes("#0ff") && value.includes("#f0f")) || (lower === "background-color" && value.includes("gradient("))) return whole
    const important = value.includes("!important") ? "!important" : ""
    let bare = value.replaceAll("!important", "").trim()
    if (lower.endsWith("filter")) bare = flattenFilter(bare, lower.includes("backdrop"), faded)
    else if (lower === "background" || lower === "background-image") bare = bare.replace(GRADIENT, flattenGradient)
    else if ((lower === "box-shadow" || lower === "text-shadow" || /^--.*shadow/.test(lower)) && !bare.includes("var(")) bare = lower === "text-shadow" ? "none" : flattenShadow(bare)
    else if ((lower.endsWith("radius") || /^--.*radius/.test(lower)) && !lower.endsWith("full")) bare = bare.replace(RADIUS, (length, amount) => Number(amount) === 0 ? length : `var(--om-radius,${length})`)
    else if ((lower === "font-family" || lower === "--font-family") && !/^(?:var\(|inherit|initial|unset)/.test(bare)) bare = `var(--om-font,${bare})`
    else if (lower === "font" && bare.includes("Motiva Sans")) bare = bare.replace(/(['"]?)Motiva Sans\1/, "var(--om-font,Motiva Sans)")
    else if (lower === "color") bare = bare.replace(/(--color-[a-z]+)-10\b/g, "$1-11")
    let role = roleOf(lower)
    if (role === "fill" && text === "dark") role = "line"
    value = recolor(bare, role)
    if (lower === "color" && tint && text === "dark") value = value.replace(GRAY, `var(--om-${tint}-on,`)
    else if (lower === "color" && tint) value = value.replace(HUE_TEXT, "var(--om-n100,")
    else if (role === "fill" && text === "light") value = value.replace(GRAY_FILL, (all, step, rest, alpha) => alpha && Number(alpha) < 0.4 ? all : `var(--om-n${Math.min(36, Number(step))},${rest}`)
    if (role === "fill" && hover) value = value.replace(HUE_FILL, all => `color-mix(in srgb,${all} 80%,var(--om-n0,#000))`)
    return `${space}${prop}${colon}${value}${important}`
  }

  const textOf = block => {
    const match = TEXT_COLOR.exec(block)
    const color = match && parseColor(match[1])
    if (!color) return ""
    const lightness = oklch(...color)[0]
    return lightness < 0.35 ? "dark" : lightness > 0.75 ? "light" : ""
  }

  const tintOf = block => {
    for (const [, value] of block.matchAll(BACKGROUND)) {
      for (const color of (value.match(COLOR) ?? []).map(parseColor)) {
        if (!color || color[3] < 0.4) continue
        const name = variable(color, "line")
        if (ACCENTS.includes(name) || name.endsWith("-low")) return name.replace(/-low$/, "")
      }
    }
    return ""
  }

  const darkSelectors = text => {
    const seen = new Map()
    for (const [, selectors, block] of text.matchAll(/([^{}]+)(\{[^{}]*\})/g)) {
      const tone = textOf(block)
      if (!tone) continue
      for (const selector of selectors.split(",")) {
        const key = selector.trim()
        if (!seen.has(key)) seen.set(key, new Set())
        seen.get(key).add(tone)
      }
    }
    return new Set([...seen].filter(([, tones]) => tones.size === 1 && tones.has("dark")).map(([selector]) => selector))
  }

  return source => {
    const held = []
    // A comment would hide the declaration after it.
    const text = source.replace(COMMENT, "$1").replace(OPAQUE, whole => {
      if (whole.includes("client_login_bg_grid")) return "none"
      held.push(whole)
      return `\x01${held.length - 1}\x02`
    })
    const alwaysDark = darkSelectors(text)
    let selector = ""

    return text.replace(SEGMENT, (found, offset) => {
      const end = text[offset + found.length] === "}" ? "}" : ""
      let body = found + end
      let tone = textOf(body)
      if (!tone && selector.split(",").every(part => alwaysDark.has(part.trim().split(":")[0]))) tone = "dark"
      const tint = tintOf(body), faded = FADED.test(body), hover = HOVER.test(selector)
      const boxless = FIELD.test(selector) && BOXLESS.test(body)
      selector = found.split(/[{};]/).at(-1)
      body = body.replace(DECLARATION, (whole, space, prop, colon, value) => rewriteDeclaration(whole, space, prop, colon, value, tone, tint, faded, hover))
      if (boxless) body = "{background-color:transparent!important;box-shadow:none!important;" + body.slice(1)
      return body.slice(0, body.length - end.length)
    }).replace(/\x01(\d+)\x02/g, (whole, index) => held[Number(index)])
  }
})()

if (typeof module === "object") module.exports = rewriteSteamCss
