class ProfileFormOptions {
  ProfileFormOptions._();

  static const List<String> roleOptions = <String>[
    'Security Analyst',
    'IT Administrator',
    'Business Owner',
    'Student',
    'Other',
  ];

  static const List<String> organizationOptions = <String>[
    'Banking & Finance',
    'Education',
    'Healthcare',
    'Government',
    'Telecommunications',
    'Technology',
    'Retail & E-commerce',
    'Other',
  ];

  static List<String> roleOptionsWithCurrent(String? currentValue) {
    return _withCurrent(currentValue, roleOptions);
  }

  static List<String> organizationOptionsWithCurrent(String? currentValue) {
    return _withCurrent(currentValue, organizationOptions);
  }

  static List<String> _withCurrent(String? currentValue, List<String> options) {
    final current = (currentValue ?? '').trim();
    final exists = options.any(
      (option) => option.toLowerCase() == current.toLowerCase(),
    );
    if (current.isEmpty || exists) {
      return options;
    }

    return <String>[current, ...options];
  }
}