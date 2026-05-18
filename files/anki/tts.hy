;; Copyright: Ankitects Pty Ltd and contributors
;; License: GNU AGPL, version 3 or later; http://www.gnu.org/licenses/agpl.html

(import os)
(import concurrent.futures [Future])
(import dataclasses [dataclass])
(import typing [List cast])
(import requests)
(import aqt [mw])
(import aqt.sound [OnDoneCallback av_player])
(import aqt.tts [TTSProcessPlayer TTSVoice])
(import anki.lang [compatMap])
(import anki.sound [AVTag TTSTag])

(setv orig-langs {
  "af" "Afrikaans"
  "ar" "Arabic"
  "bn" "Bengali"
  "bs" "Bosnian"
  "ca" "Catalan"
  "cs" "Czech"
  "cy" "Welsh"
  "da" "Danish"
  "de" "German"
  "el" "Greek"
  "en-au" "English (Australia)"
  "en-ca" "English (Canada)"
  "en-gb" "English (UK)"
  "en-gh" "English (Ghana)"
  "en-ie" "English (Ireland)"
  "en-in" "English (India)"
  "en-ng" "English (Nigeria)"
  "en-nz" "English (New Zealand)"
  "en-ph" "English (Philippines)"
  "en-tz" "English (Tanzania)"
  "en-uk" "English (UK)"
  "en-us" "English (US)"
  "en-za" "English (South Africa)"
  "eo" "Esperanto"
  "es-es" "Spanish (Spain)"
  "es-us" "Spanish (United States)"
  "et" "Estonian"
  "fi" "Finnish"
  "fr-ca" "French (Canada)"
  "fr-fr" "French (France)"
  "gu" "Gujarati"
  "hi" "Hindi"
  "hr" "Croatian"
  "hu" "Hungarian"
  "hy" "Armenian"
  "id" "Indonesian"
  "is" "Icelandic"
  "it" "Italian"
  "ja" "Japanese"
  "jw" "Javanese"
  "km" "Khmer"
  "kn" "Kannada"
  "ko" "Korean"
  "la" "Latin"
  "lv" "Latvian"
  "mk" "Macedonian"
  "ml" "Malayalam"
  "mr" "Marathi"
  "my" "Myanmar (Burmese)"
  "ne" "Nepali"
  "nl" "Dutch"
  "no" "Norwegian"
  "pl" "Polish"
  "pt-br" "Portuguese (Brazil)"
  "pt-pt" "Portuguese (Portugal)"
  "ro" "Romanian"
  "ru" "Russian"
  "si" "Sinhala"
  "sk" "Slovak"
  "sq" "Albanian"
  "sr" "Serbian"
  "su" "Sundanese"
  "sv" "Swedish"
  "sw" "Swahili"
  "ta" "Tamil"
  "te" "Telugu"
  "th" "Thai"
  "tl" "Filipino"
  "tr" "Turkish"
  "uk" "Ukrainian"
  "ur" "Urdu"
  "vi" "Vietnamese"
  "zh-cn" "Chinese (Mandarin/China)"
  "zh-tw" "Chinese (Mandarin/Taiwan)"})

(defclass [dataclass] DummyVoice [TTSVoice]
  None)

(defclass DummyPlayer [TTSProcessPlayer]
  (defn get_available_voices [self]
    (setv voices [])
    (for [[code name] (.items orig-langs)]
      (if (in "-" code)
          (do
            (setv [head tail] (.split code "-"))
            (setv std_code f"{head}_{(.upper tail)}"))
          (do
            (setv std_code (.get compatMap code))
            (when (not std_code)
              (continue))))
      (.append voices (DummyVoice :name "dummy" :lang std_code)))
    voices)

  (defn _play [self tag]
    (assert (isinstance tag TTSTag))
    (setv match (.voice_for_tag self tag))
    (assert match)
    (let [voice (cast DummyPlayer match.voice)]
      (when (not (.strip tag.field_text))
        (return))
      (setv self._tmpfile (+ (.temp_file_for_tag_and_voice self tag match.voice) ".mp3"))
      (when (os.path.exists self._tmpfile)
        (return))
      (setv r (.get requests f"https://dict.youdao.com/dictvoice?type=2&audio={tag.field_text}"))
      (with [f (open self._tmpfile "wb")]
        (.write f r.content))))

  (defn _on_done [self ret cb]
    (.result ret)
    (.insert_file av_player self._tmpfile)
    (cb))

  (defn stop [self]
    None))

(.append av_player.players (DummyPlayer mw.taskman))
