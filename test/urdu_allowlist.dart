/// Latin-script text that is allowed to stay as-is in Urdu mode:
/// brand names, medical abbreviations Pakistani users read in English,
/// and test fixtures.
const List<String> kUrduAllowedLatin = [
  'Wellness Saheli',
  'Groq',
  'PCOS',
  'IUD',
  'AI',
  'BMI',
  'HIV',
  'HTTP',
  // Test fixtures (user data, never translated).
  'a@b.co',
  'Ayesha',
  'Felt good after a walk.',
  'Long day.',
  'Hi Saheli',
  'Hello! How are you?',
  'LogisticRegression',
];
