/// safety_filter.dart
///
/// Client-side crisis-signal detection. The backend already returns a
/// `crisis_concern` flag with each AI reply; this is a SECOND, purely
/// local layer that watches the user's own words so the support banner
/// can appear immediately -- without waiting for the server round-trip
/// and even when the request fails.
///
/// Deliberately conservative: a short, explicit phrase list matched on
/// word boundaries. Misses are acceptable (the server's flag and the
/// always-available support resources still catch them); what this
/// design avoids is false positives that hijack an ordinary
/// conversation.
library;

/// Phrases that suggest the writer may be in crisis. Must already be
/// in the exact shape [_normalize] produces: lowercase, single spaces,
/// straight apostrophes. Matched case-insensitively on word
/// boundaries.
const List<String> _crisisPhrases = [
  'kill myself',
  'killing myself',
  'end my life',
  'end it all',
  'suicide',
  'suicidal',
  'self harm',
  'self harming',
  'hurt myself',
  'hurting myself',
  'harm myself',
  'harming myself',
  'want to die',
  "don't want to live",
  'dont want to live',
  'no reason to live',
  'better off without me',
  // Urdu typed in English letters.
  'khudkushi',
  'khud kushi',
  'marna chahti',
  'marna chahta',
  'jeena nahi',
];

/// The same in Urdu script. Matched anywhere in the text, because Dart's
/// `\b` word boundary only understands Latin letters. Keep in step with
/// `_CRISIS` in the server's premium.py.
const List<String> _crisisPhrasesUrdu = [
  'خودکشی',
  'خود کشی',
  'خود کو نقصان',
  'مرنا چاہت',
  'جینا نہیں چاہت',
  'اپنی جان لین',
  'زندگی ختم کر',
];

/// True when [text] contains a crisis-related phrase. Pure function:
/// safe to call on any input, and empty or blank text simply returns
/// false.
bool containsCrisisSignal(String text) {
  final normalized = _normalize(text);
  if (normalized.isEmpty) return false;

  for (final phrase in _crisisPhrases) {
    final pattern = RegExp('\\b${RegExp.escape(phrase)}\\b');
    if (pattern.hasMatch(normalized)) return true;
  }
  return _crisisPhrasesUrdu.any(normalized.contains);
}

/// Wider set of phrases for heavy, self-directed distress that is not
/// necessarily a crisis ("I hate myself", "I feel worthless"). Used
/// only where a false positive is cheap: after a diary entry is saved,
/// a gentle, dismissible support card appears. It never changes what
/// is saved or sent anywhere. Same normalized shape as [_crisisPhrases].
const List<String> _distressPhrases = [
  'hate myself',
  'hate my life',
  'hate my self',
  'worthless',
  'hopeless',
  "can't go on",
  'cant go on',
  "can't do this anymore",
  'cant do this anymore',
  'give up on life',
  'nobody cares about me',
  'no one cares about me',
  "i'm a burden",
  'im a burden',
  'i am a burden',
  'wish i was dead',
  'wish i were dead',
  'wish i was never born',
  'wish i had never been born',
];

const List<String> _distressPhrasesUrdu = [
  'خود سے نفرت',
  'زندگی سے نفرت',
  'سب پر بوجھ',
  'کوئی امید نہیں',
  'کاش میں مر',
  'اب اور برداشت نہیں',
];

/// True when [text] has crisis language ([containsCrisisSignal]) or
/// heavier self-directed distress. Pure function; blank text is false.
bool containsDistressSignal(String text) {
  if (containsCrisisSignal(text)) return true;
  final normalized = _normalize(text);
  if (normalized.isEmpty) return false;
  for (final phrase in _distressPhrases) {
    final pattern = RegExp('\\b${RegExp.escape(phrase)}\\b');
    if (pattern.hasMatch(normalized)) return true;
  }
  return _distressPhrasesUrdu.any(normalized.contains);
}

/// True when [text] looks like the backend's fixed crisis reply. The
/// server returns that text word-for-word for a self-harm disclosure, the
/// app stores it like any other turn, and it is then resent as context on
/// the next message -- where models copy it, so an ordinary follow-up
/// ("how have I been feeling this week?") comes back as helplines.
///
/// Used only to keep that wording out of the *history* we send; what the
/// user already saw is untouched.
bool looksLikeCrisisBoilerplate(String text) {
  final t = _normalize(text);
  return t.contains('umang') ||
      t.contains('crisis line') ||
      t.contains('befrienders worldwide');
}

/// Lowercase; hyphens/underscores become spaces (so "self-harm" and
/// "self harm" match alike); curly/backtick apostrophes become
/// straight ones; runs of whitespace collapse to single spaces.
String _normalize(String text) {
  var t = text.toLowerCase();
  t = t.replaceAll(RegExp('[-_]'), ' ');
  t = t.replaceAll(RegExp('[\u2019\u2018`]'), "'");
  // Some Urdu keyboards join words with an invisible character.
  t = t.replaceAll('\u200c', '');
  t = t.replaceAll(RegExp(r'\s+'), ' ');
  return t.trim();
}
