# Japanese with the Kongs

The Japanese version has its own script. It isn't a line-by-line translation: hints, jokes and Klubba's whole character
are new. Start here, then read [the script, scene by scene](script.md), use the [dictionary](dictionary.md) when you
get stuck, and finish with [names, puns and oddities](oddities.md).

Numbers are the shared string numbers of the European version: `python3 tools/parallel_text.py 87` prints that string in
every language from your own ROM. J18 and J144 are two strings that only the Japanese version has.

## What you need to read it

**Only kana.** There isn't one kanji in the script: about 17,400 hiragana, 7,400 katakana. That is normal for
a children's game of the time, and good for beginners who know the two kana tables. The price is that words with the
same sound look the same, so this guide gives the kanji as well.

**Spaces.** Japanese is normally written without them. Without kanji it would be a soup of syllables, so the game puts a space
between phrases.

**Two long-vowel marks.** Katakana words stretch a vowel with `ー`. Menus use it (`バナナコイン`, `ボーナス`), but in
speech bubbles the script nearly always writes a wavy line instead: `ドンキ～`, `クランキ～`, `ゲ～ム`. The wave appears 769 times, the
straight line 376 times. Read both as "hold the vowel".

**Two borrowed letters.** The game's font has no katakana ヘ (he) and リ (ri). It draws the hiragana へ and り, which look
nearly the same. `tools/text.py` puts the right letters back.

## Buttons and menus first

| No. | Japanese | Reading, kanji | Meaning |
|---|---|---|---|
| 55 | はい | hai | Yes |
| 56 | いいえ | iie | No |
| 149 | けす | *kesu* 消す | Erase |
| 150 | コピーする | *kopī suru* | Copy |
| 152 | げんご | *gengo* 言語 | Language |
| 147 | あなたの なまえは？ | *anata no namae wa?* 名前 | Your name? |
| 148 | ファイルをえらんでね | *fairu o erande ne* 選んでね | Pick a file, okay? |
| 143 | アドベンチャー | *adobenchā* | "Adventure": the Start entry |
| 163 | 「スタート」をおして | *sutāto o oshite* 押して | Press START and … |
| 157 | どのワールドにいく？ | *dono wārudo ni iku?* 行く | Which world will you go to? |
| 201 | でんげんをきらないで | *dengen o kiranaide* 電源を切らないで | Don't switch off the power |
| 854 | いちについて | *ichi ni tsuite* 位置について | On your marks |
| 854 | よーい | *yōi* 用意 | Get set |
| 854 | ドン！ | *don!* | Bang! (go) |
| 855 | じかんぎれ！ | *jikangire!* 時間切れ | Time's up! |

## One "I", many people

Japanese shows who is talking through the word for "I" and the ending of the sentence. This is called *yakuwarigo* 役割語, "role
language". Nobody has to say who is speaking:

| Speaker | "I" | Ending | Sounds like |
|---|---|---|---|
| Cranky | ワシ *washi* | ～じゃ *ja*, ～のう *nō*, ～わい *wai* | The old man of films and comics. Real grandfathers rarely talk like that. |
| K. Rool | オレさま *ore-sama* | ～だ, ～ぞ | "My magnificent self" |
| Klubba | おれさま *ore-sama* | ～じゃぁ, オラオラ | A thug |
| Funky | オレ *ore* | ～さ, ～だぜ | A surfer who sprinkles English over everything |
| Swanky | わたくし *watakushi* | ～でございます | A host in a glittering jacket |
| Wrinkly | わたくし *watakushi* | ～ましょうね, ～のよ | A kind lady teacher |
| Diddy or DK | オイラ *oira* | ～さ, ～よ | A cheeky boy |

## Grammar you can hear in the game

| No. | Japanese | Reading | What to notice |
|---|---|---|---|
| 263 | いますぐいくの！ | *ima sugu iku no!* | *no* at the end makes a firm statement, often in women's and children's speech |
| 268 | ハネがまだ たりんのう。 | *hane ga mada tarin nō* | *tarin* = *tarinai* 足りない, "isn't enough". Old men and thugs say *-n* for *-nai*. |
| 269 | パワ～アップしてもらう | *pawā appu shite morau* | *-te morau* = have somebody do it for you |
| 302 | さあ、えらぶんじゃ。 | *sā, erabu n ja* | *-n ja* = *-n da*: "you are to choose" |
| 261 | せいては ことを しそんじる。 | *seite wa koto o shisonjiru* | A proverb: haste makes waste (急いては事を仕損じる) |
