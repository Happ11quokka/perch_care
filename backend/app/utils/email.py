import smtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from app.config import get_settings

# subject, title, lead, valid, ignore
_RESET_TEXT = {
    "ko": (
        "[Perch Care] 비밀번호 재설정 코드",
        "비밀번호 재설정",
        "아래 코드를 앱에 입력하면 비밀번호를 다시 만들 수 있어요.",
        "이 코드는 10분 동안 쓸 수 있어요.",
        "직접 요청하지 않았다면 이 메일을 무시해 주세요.",
    ),
    "en": (
        "[Perch Care] Your password reset code",
        "Reset your password",
        "Enter this code in the app to create a new password.",
        "This code is valid for 10 minutes.",
        "If you didn't request this, you can ignore this email.",
    ),
    "zh": (
        "[Perch Care] 重置密码验证码",
        "重置密码",
        "请在应用中输入以下验证码以重新设置密码。",
        "验证码10分钟内有效。",
        "如非本人操作，请忽略此邮件。",
    ),
}
_SIGNUP_TEXT = {
    "ko": (
        "[Perch Care] 가입 확인 코드",
        "이메일 확인",
        "아래 코드를 앱에 입력하면 가입이 끝나요.",
        "이 코드는 10분 동안 쓸 수 있어요.",
        "직접 요청하지 않았다면 이 메일을 무시해 주세요.",
    ),
    "en": (
        "[Perch Care] Your sign-up code",
        "Confirm your email",
        "Enter this code in the app to finish signing up.",
        "This code is valid for 10 minutes.",
        "If you didn't request this, you can ignore this email.",
    ),
    "zh": (
        "[Perch Care] 注册验证码",
        "验证邮箱",
        "请在应用中输入以下验证码以完成注册。",
        "验证码10分钟内有效。",
        "如非本人操作，请忽略此邮件。",
    ),
}

# subject와 title, 본문 문단. {provider}는 새로 연결한 로그인의 이름이다.
_LOGIN_ADDED_TEXT = {
    "ko": (
        "{provider} 로그인이 추가됐어요",
        "이 이메일을 쓰는 {provider} 계정으로 로그인해서, 같은 이메일의 Perch Care 계정에 연결했어요. 새와 기록은 그대로예요.",
        "이 이메일을 확인한 기록이 없어서, 계정을 지키려고 전에 쓰던 비밀번호와 연결된 로그인을 지우고 전에 로그인한 모든 기기에서 로그아웃했어요. 지금은 {provider}로만 로그인할 수 있어요.",
        "비밀번호를 쓰려면 앱의 로그인 화면에서 이 이메일로 비밀번호를 다시 만들어 주세요.",
        "다른 계정으로도 로그인하려면 먼저 {provider}로 로그인한 뒤 앱 설정의 ‘연결된 계정’에서 다시 연결해 주세요. 연결하기 전에 그 계정으로 로그인하면 새가 없는 새 계정이 열릴 수 있어요.",
        "직접 로그인한 것이 아니라면 이 메일에 답장해 주세요. 도와드릴게요.",
    ),
    "en": (
        "{provider} login added",
        "The {provider} account that uses this email was used to log in, so we linked it to the Perch Care account with the same email. Your birds and records are still there.",
        "We had no record of this email being confirmed. To protect the account, we removed the earlier password and linked logins and logged out every device that was logged in before. For now, {provider} is the only way to log in.",
        "To use a password, reset it with this email on the app's login screen.",
        "To log in with another account too, log in with {provider} first, then link it again in the app under Settings > Linked accounts. If you log in with that account before linking it, a new account without your birds may open.",
        "If this wasn't you, reply to this email and we'll help.",
    ),
    "zh": (
        "已添加 {provider} 登录方式",
        "使用此邮箱的 {provider} 账号登录了 Perch Care，我们已将它关联到同一邮箱的账号。您的鸟和记录都还在。",
        "我们没有此邮箱的验证记录。为了保护账号，我们移除了之前的密码和已关联的登录方式，并让之前登录的所有设备退出登录。目前只能通过 {provider} 登录。",
        "如需使用密码，请在应用的登录页面用此邮箱重新设置密码。",
        "如需同时使用其他账号登录，请先通过 {provider} 登录，再在应用“设置”的“关联账号”中重新关联。如果在关联之前用那个账号登录，可能会打开一个没有您的鸟的新账号。",
        "如果不是您本人登录的，请回复此邮件，我们会为您提供帮助。",
    ),
}
# subject와 title, 본문 문단.
_PASSWORD_RESET_TEXT = {
    "ko": (
        "비밀번호를 다시 만들었어요",
        "메일로 보낸 코드로 이 이메일의 Perch Care 계정 비밀번호를 다시 만들었어요. 새와 기록은 그대로예요.",
        "이 이메일을 확인한 기록이 없어서, 계정을 지키려고 연결돼 있던 소셜 로그인을 끊고 모든 기기에서 로그아웃했어요. 이제 이 이메일과 새 비밀번호로 로그인해 주세요.",
        "소셜 계정으로도 로그인하려면 먼저 이메일로 로그인한 뒤 앱 설정의 ‘연결된 계정’에서 다시 연결해 주세요. 연결하기 전에 그 계정으로 로그인하면 새가 없는 새 계정이 열릴 수 있어요.",
        "직접 바꾼 것이 아니라면 이 메일에 답장해 주세요. 도와드릴게요.",
    ),
    "en": (
        "Your password was reset",
        "The password was reset for the Perch Care account with this email, using the code we sent here. Your birds and records are still there.",
        "We had no record of this email being confirmed. To protect the account, we unlinked the social logins that were linked before and logged out every device. Now log in with this email and your new password.",
        "To log in with a social account too, log in with your email first, then link it again in the app under Settings > Linked accounts. If you log in with that account before linking it, a new account without your birds may open.",
        "If this wasn't you, reply to this email and we'll help.",
    ),
    "zh": (
        "密码已重新设置",
        "已使用我们发送到此邮箱的验证码，为此邮箱的 Perch Care 账号重新设置了密码。您的鸟和记录都还在。",
        "我们没有此邮箱的验证记录。为了保护账号，我们解除了之前关联的社交账号登录方式，并让所有设备退出登录。现在请使用此邮箱和新密码登录。",
        "如需同时使用社交账号登录，请先用邮箱登录，再在应用“设置”的“关联账号”中重新关联。如果在关联之前用那个账号登录，可能会打开一个没有您的鸟的新账号。",
        "如果不是您本人操作的，请回复此邮件，我们会为您提供帮助。",
    ),
}
_PROVIDER_NAME = {"google": "Google", "apple": "Apple", "kakao": "Kakao"}


def send_reset_code_email(to_email: str, code: str, language: str) -> None:
    """비밀번호 재설정 코드를 보낸다. 모르는 언어는 영어로 보낸다."""
    _send_code(to_email, code, _RESET_TEXT.get(language, _RESET_TEXT["en"]))


def send_signup_code_email(to_email: str, code: str, language: str) -> None:
    """가입 확인 코드를 보낸다. 모르는 언어는 영어로 보낸다."""
    _send_code(to_email, code, _SIGNUP_TEXT.get(language, _SIGNUP_TEXT["en"]))


def send_login_added_email(to_email: str, provider: str, language: str) -> None:
    """소셜 로그인이 자동으로 연결되면서 전의 로그인이 지워졌다고 알린다. 모르는 언어는 영어로 보낸다.

    로그인되는 링크나 코드는 넣지 않는다. 도움은 답장으로 받는다. 답장은 보낸 주소(smtp_user)로 온다.
    """
    name = "카카오" if (language, provider) == ("ko", "kakao") else _PROVIDER_NAME[provider]
    _send_notice(to_email, *(
        line.format(provider=name) for line in _LOGIN_ADDED_TEXT.get(language, _LOGIN_ADDED_TEXT["en"])))


def send_password_reset_email(to_email: str, language: str) -> None:
    """비밀번호를 다시 만들면서 전에 연결된 소셜 로그인이 지워졌다고 알린다. 모르는 언어는 영어로 보낸다.

    링크나 코드를 넣지 않고 도움은 답장으로 받는다. send_login_added_email과 같다.
    """
    _send_notice(to_email, *_PASSWORD_RESET_TEXT.get(language, _PASSWORD_RESET_TEXT["en"]))


def _send_notice(to_email: str, title: str, *paragraphs: str) -> None:
    body = "".join(
        f'<p style="color: #97928A; font-size: 14px; margin-bottom: 16px;">{p}</p>' for p in paragraphs)
    html = f"""\
    <div style="font-family: 'Pretendard', Arial, sans-serif; max-width: 480px; margin: 0 auto; padding: 32px;">
      <h2 style="color: #1A1A1A; margin-bottom: 24px;">{title}</h2>
      {body}
    </div>
    """
    _deliver(to_email, f"[Perch Care] {title}", "\n\n".join([title, *paragraphs]), html)


def _send_code(to_email: str, code: str, content: tuple[str, str, str, str, str]) -> None:
    subject, title, lead, valid, ignore = content
    text = f"{title}: {code}\n\n{valid}"
    html = f"""\
    <div style="font-family: 'Pretendard', Arial, sans-serif; max-width: 480px; margin: 0 auto; padding: 32px;">
      <h2 style="color: #1A1A1A; margin-bottom: 8px;">{title}</h2>
      <p style="color: #97928A; font-size: 14px; margin-bottom: 24px;">
        {lead}
      </p>
      <div style="background: linear-gradient(to right, #FF9A42, #FF7C2A); border-radius: 12px; padding: 24px; text-align: center; margin-bottom: 24px;">
        <span style="font-size: 32px; font-weight: 700; color: white; letter-spacing: 8px;">{code}</span>
      </div>
      <p style="color: #97928A; font-size: 12px;">
        {valid}<br>
        {ignore}
      </p>
    </div>
    """
    _deliver(to_email, subject, text, html)


def _deliver(to_email: str, subject: str, text: str, html: str) -> None:
    """Gmail SMTP로 보낸다. 설정하지 않은 개발 서버에서는 화면에 찍는다."""
    settings = get_settings()
    if not settings.smtp_user or not settings.smtp_password:
        print(f"[DEV] SMTP not configured. {subject} for {to_email}: {text}")
        return

    msg = MIMEMultipart("alternative")
    msg["Subject"] = subject
    msg["From"] = settings.smtp_user
    msg["To"] = to_email
    msg.attach(MIMEText(text, "plain"))
    msg.attach(MIMEText(html, "html"))

    # 앱은 10초를 기다린다. 메일 서버가 답하지 않으면 그 전에 실패로 끝낸다.
    with smtplib.SMTP(settings.smtp_host, settings.smtp_port, timeout=8) as server:
        server.starttls()
        server.login(settings.smtp_user, settings.smtp_password)
        server.sendmail(settings.smtp_user, to_email, msg.as_string())
