/// 서버(`backend/app/schemas/auth.py`)와 같은 비밀번호 규칙: 8자 이상, 영문과 숫자.
bool isValidPassword(String password) =>
    password.length >= 8 &&
    password.contains(RegExp('[A-Za-z]')) &&
    password.contains(RegExp('[0-9]'));

/// 오타를 거르는 정도로만 본다. 특이하지만 쓸 수 있는 주소를 막지 않는다.
bool isValidEmail(String email) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
