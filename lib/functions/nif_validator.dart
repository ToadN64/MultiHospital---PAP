bool isValidNIF(String contrib) {
  if (contrib.isEmpty || contrib.length < 9) return false;
  var s = List<String>.generate(9, (index) => contrib[index]);
  if (s[0] == "1" || s[0] == "2" || s[0] == "3" || s[0] == "5" || s[0] == "6" || s[0] == "7" || s[0] == "8" || s[0] == "9") {
    int checkDigit = int.parse(s[0]) * 9;
    for (int i = 2; i <= 8; i++) {
      checkDigit = checkDigit + (int.parse(s[i - 1]) * (10 - i));
    }
    checkDigit = 11 - (checkDigit % 11);
    if (checkDigit >= 10) checkDigit = 0;
    if (checkDigit == int.parse(s[8])) return true;
  }
  return false;
}