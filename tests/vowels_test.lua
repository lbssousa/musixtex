-- Unit tests for tex/musixlyr-vowels.lua.
-- Run from the repository root: texlua tests/vowels_test.lua
kpse.set_program_name("luatex")
package.path = "tex/?.lua;" .. package.path
local M = require("musixlyr-vowels")
M.rules_file = "tex/musixlyr-vowels.dat"

local failures, count = 0, 0
local function centre(syllable, lang)
  local r = M.split(syllable, lang)
  if r == "" then return nil end
  local pre, len = r:match("(%d+),(%d+)")
  pre, len = tonumber(pre), tonumber(len)
  local t = {}
  for _, c in utf8.codes(syllable) do t[#t + 1] = utf8.char(c) end
  return table.concat(t, "", pre + 1, pre + len)
end
local function check(syllable, lang, want)
  count = count + 1
  local got = centre(syllable, lang)
  if got ~= want then
    failures = failures + 1
    print(string.format("FAIL %-8s %-10s want %s, got %s", lang, syllable,
      tostring(want), tostring(got)))
  end
end

-- Latin (Gregorio's defaults)
check("Ky", "latin", "y")
check("ri", "latin", "i")
check("e", "latin", "e")
check("lé", "latin", "é")
check("son", "latin", "o")
check("quam", "latin", "a")      -- u is a prefix before a vowel
check("iu", "latin", "u")        -- i is a prefix before a vowel
check("cae", "latin", "ae")
check("lau", "latin", "au")
check("ei", "latin", "ei")
check("Chri", "latin", "i")
check("a~e", "latin", "a")      -- a lyric tie is a consonant
check("ria~ao", "pt", "ia")
check("stus", "latin", "u")
check("la", "la", "a")           -- alias
-- Portuguese
check("glói", "pt", "ói")
check("ção", "portuguese", "ão")
check("quei", "pt", "ei")        -- qu is a prefix
check("guar", "pt", "a")
check("mãe", "pt", "ãe")
check("pão", "pt", "ão")
check("viu", "pt", "iu")
-- English: suffix and secondary
check("now", "en", "ow")
check("hwyl", "en", "y")
check("rhythm", "en", "y")
-- Church Slavonic secondary
check("krv", "cu", "r")
-- no centre, or not plain text
check("hmm", "latin", nil)
check("\\'e", "latin", nil)
check("{a}", "latin", nil)
check("a b", "latin", nil)
check("", "latin", nil)
-- unknown language falls back to Latin
check("quam", "xx", "a")

print(string.format("\n%d/%d passed", count - failures, count))
os.exit(failures == 0 and 0 or 1)
