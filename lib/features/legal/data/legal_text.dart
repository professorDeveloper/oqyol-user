class LegalSection {
  const LegalSection({required this.heading, required this.paragraphs});

  final String heading;
  final List<String> paragraphs;
}

class LegalText {
  LegalText._();

  static const List<LegalSection> privacy = [
    LegalSection(
      heading: 'Introduction',
      paragraphs: [
        'Oq yo\'l ("we", "our", "us") respects your privacy and is committed to protecting your personal data. This Privacy Policy explains how we collect, use, store, and protect your information when you use the Oq yo\'l passenger mobile app.',
      ],
    ),
    LegalSection(
      heading: 'Data we collect',
      paragraphs: [
        '• Account: first name, last name, phone number, profile photo.',
        '• Device: device model, operating system, device identifier, push token.',
        '• Usage: viewed routes, search history, your orders, ratings you give.',
        '• Location: pickup and destination regions/districts you choose to create a trip. We do not track your real-time location in the background.',
        '• Communication: metadata for calls or messages between you and your driver (we do not record the content).',
      ],
    ),
    LegalSection(
      heading: 'How we use your data',
      paragraphs: [
        '• Match you with available drivers along your selected route.',
        '• Create, deliver, and manage your trip orders and offers.',
        '• Verify your identity by SMS (OTP) and protect your account.',
        '• Provide customer support and resolve disputes.',
        '• Calculate ratings and improve safety on the platform.',
        '• Send push notifications about your active trips and account (with your consent).',
        '• Analyze aggregate usage to improve service quality.',
      ],
    ),
    LegalSection(
      heading: 'Sharing your data',
      paragraphs: [
        'We do not sell your personal data. We share limited information only in the following cases:',
        '• With drivers: your first name, phone number, and pickup/destination regions when an order is created or accepted.',
        '• With service providers: hosting, SMS gateway, push notification provider — strictly for delivering our service to you.',
        '• With authorities: when required by law, court order, or to protect rights and safety.',
      ],
    ),
    LegalSection(
      heading: 'Data retention',
      paragraphs: [
        'We keep your data while your account is active. When you delete your account through the in-app deletion flow (with SMS confirmation), we permanently remove your personal data within 30 days, except where retention is required by law (e.g. tax or anti-fraud records).',
      ],
    ),
    LegalSection(
      heading: 'Your rights',
      paragraphs: [
        '• View and update your profile information at any time.',
        '• Delete your account through Profile → Delete account (requires SMS confirmation).',
        '• Turn off push notifications from your device settings.',
        '• Contact our support to request a copy of your data.',
      ],
    ),
    LegalSection(
      heading: 'Age limit',
      paragraphs: [
        'Oq yo\'l is intended for users aged 18 and over. We do not knowingly collect data from minors. If you believe a minor has registered, please contact us.',
      ],
    ),
    LegalSection(
      heading: 'Security',
      paragraphs: [
        'We use industry-standard measures (HTTPS, encrypted token storage on device, rotating refresh tokens) to protect your data. No method of transmission is 100% secure, so we cannot guarantee absolute security.',
      ],
    ),
    LegalSection(
      heading: 'Changes to this policy',
      paragraphs: [
        'We may update this Privacy Policy from time to time. We will notify you of significant changes through the app or by SMS. Continued use of the app after changes means you accept the updated policy.',
      ],
    ),
    LegalSection(
      heading: 'Contact',
      paragraphs: [
        'For any privacy questions or requests, contact us at support@oqyol.uz.',
      ],
    ),
  ];

  static const List<LegalSection> terms = [
    LegalSection(
      heading: 'Acceptance',
      paragraphs: [
        'By creating an account or using the Oq yo\'l passenger mobile app, you agree to these Terms of Service. If you do not agree, please do not use the app.',
      ],
    ),
    LegalSection(
      heading: 'About the service',
      paragraphs: [
        'Oq yo\'l is a technology platform that connects passengers with independent drivers for intercity rides within Uzbekistan. We are not a transportation provider — drivers operate as independent contractors and are solely responsible for the rides they offer.',
      ],
    ),
    LegalSection(
      heading: 'Account requirements',
      paragraphs: [
        '• You must be at least 18 years old.',
        '• You must have a valid Uzbekistan phone number (+998).',
        '• You must provide accurate information during registration.',
        '• You are responsible for keeping your phone and account secure.',
      ],
    ),
    LegalSection(
      heading: 'Your responsibilities',
      paragraphs: [
        '• Treat drivers and other passengers with respect.',
        '• Provide correct pickup and destination information.',
        '• Follow safety rules during the ride (seat belt, no smoking, etc.).',
        '• Pay the agreed price directly to the driver in cash unless another method is announced.',
        '• Do not abuse the platform with fake orders, harassment, or fraudulent activity.',
      ],
    ),
    LegalSection(
      heading: 'Orders and pricing',
      paragraphs: [
        '• When you create an order, the suggested base price comes from the chosen route.',
        '• Drivers may bid with a different price — you can accept or reject each offer.',
        '• Once you accept an offer, the trip and price are confirmed.',
        '• Final payment is settled between you and the driver at the time of the trip.',
      ],
    ),
    LegalSection(
      heading: 'Cancellation',
      paragraphs: [
        '• You can cancel a trip for free while it is OPEN (no offer accepted yet).',
        '• After you accept an offer, cancellation may affect your rating and a cancellation fee may apply to compensate the driver.',
        '• Drivers may also cancel; in that case the order returns to OPEN.',
      ],
    ),
    LegalSection(
      heading: 'Ratings and conduct',
      paragraphs: [
        'After every completed trip, you and the driver may rate each other. Repeated low ratings or reports of misconduct may lead to a warning, temporary suspension, or permanent account termination.',
      ],
    ),
    LegalSection(
      heading: 'Limitation of liability',
      paragraphs: [
        'Oq yo\'l provides the platform "as is" and is not liable for the actions of drivers or other users. To the maximum extent permitted by law, we are not responsible for indirect, incidental, or consequential damages arising from your use of the service.',
      ],
    ),
    LegalSection(
      heading: 'Termination',
      paragraphs: [
        '• You may delete your account at any time via Profile → Delete account (requires SMS confirmation).',
        '• We may suspend or terminate accounts that violate these Terms or applicable law.',
      ],
    ),
    LegalSection(
      heading: 'Governing law',
      paragraphs: [
        'These Terms are governed by the laws of the Republic of Uzbekistan. Any disputes shall be resolved in the competent courts of Tashkent.',
      ],
    ),
    LegalSection(
      heading: 'Changes',
      paragraphs: [
        'We may update these Terms from time to time. Significant changes will be announced in the app. Continued use after changes means you accept the updated Terms.',
      ],
    ),
    LegalSection(
      heading: 'Contact',
      paragraphs: [
        'For any questions about these Terms, contact support@oqyol.uz.',
      ],
    ),
  ];
}
