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


def send_reset_code_email(to_email: str, code: str, language: str) -> None:
    """비밀번호 재설정 코드를 보낸다. 모르는 언어는 영어로 보낸다."""
    _send_code(to_email, code, _RESET_TEXT.get(language, _RESET_TEXT["en"]))


def send_signup_code_email(to_email: str, code: str, language: str) -> None:
    """가입 확인 코드를 보낸다. 모르는 언어는 영어로 보낸다."""
    _send_code(to_email, code, _SIGNUP_TEXT.get(language, _SIGNUP_TEXT["en"]))


def _send_code(to_email: str, code: str, content: tuple[str, str, str, str, str]) -> None:
    """Gmail SMTP로 코드를 보낸다."""
    settings = get_settings()
    subject, title, lead, valid, ignore = content

    if not settings.smtp_user or not settings.smtp_password:
        print(f"[DEV] SMTP not configured. {subject} for {to_email}: {code}")
        return

    msg = MIMEMultipart("alternative")
    msg["Subject"] = subject
    msg["From"] = settings.smtp_user
    msg["To"] = to_email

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

    msg.attach(MIMEText(text, "plain"))
    msg.attach(MIMEText(html, "html"))

    # 앱은 10초를 기다린다. 메일 서버가 답하지 않으면 그 전에 실패로 끝낸다.
    with smtplib.SMTP(settings.smtp_host, settings.smtp_port, timeout=8) as server:
        server.starttls()
        server.login(settings.smtp_user, settings.smtp_password)
        server.sendmail(settings.smtp_user, to_email, msg.as_string())
