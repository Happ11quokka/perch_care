/// [word] 뒤에 받침에 맞는 조사를 붙인다: `withParticle('콩이', '은', '는')` → 콩이는.
///
/// 한글로 끝나지 않으면 읽는 법을 알 수 없어 `Coco은(는)`처럼 둘 다 적는다.
String withParticle(String word, String afterConsonant, String afterVowel) {
  final last = word.isEmpty ? 0 : word.runes.last;
  if (last < 0xAC00 || last > 0xD7A3) {
    return '$word$afterConsonant($afterVowel)';
  }
  final hasFinalConsonant = (last - 0xAC00) % 28 != 0;
  return word + (hasFinalConsonant ? afterConsonant : afterVowel);
}
