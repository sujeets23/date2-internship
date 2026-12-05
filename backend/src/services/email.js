import nodemailer from 'nodemailer';

function isSmtpConfigured() {
  return Boolean(
    process.env.SMTP_HOST &&
      process.env.SMTP_USER &&
      process.env.SMTP_PASS
  );
}

export async function sendTransactionalEmail({ to, subject, text, html }) {
  if (!isSmtpConfigured()) {
    return {
      delivered: false,
      reason: 'smtp_not_configured',
      message:
        'Email delivery requires SMTP_HOST, SMTP_USER, and SMTP_PASS environment variables on the server.',
    };
  }

  const transporter = nodemailer.createTransport({
    host: process.env.SMTP_HOST,
    port: Number(process.env.SMTP_PORT || 587),
    secure: process.env.SMTP_SECURE === 'true',
    auth: {
      user: process.env.SMTP_USER,
      pass: process.env.SMTP_PASS,
    },
  });

  await transporter.sendMail({
    from: process.env.SMTP_FROM || 'Date² <no-reply@date2.app>',
    to,
    subject,
    text,
    html,
  });

  return { delivered: true };
}
