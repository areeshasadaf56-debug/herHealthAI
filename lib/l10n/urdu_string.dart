// Urdu translations. Key = the exact English text used in the app.
// Anything not listed here simply stays in English, so it is always safe
// to add more entries. (Medical wording should be reviewed by a native
// Urdu speaker / clinician before release.)
import '../config/disclosures.dart';
import 'ur_extra.dart';
import 'ur_strings.dart';

const Map<String, String> _ur = {
  // -- Wellbeing AI check-in (Claude-style screen) --
  // NOTE: keys for strings that already exist elsewhere in this map
  // ('No past chats yet.', 'Attach a photo or document', 'Listening…',
  // 'Voice message', 'Stop recording', 'Befrienders Worldwide…') are NOT
  // repeated here -- const maps forbid duplicate keys.
  'Saheli is thinking…': 'صحت ساتھی سوچ رہی ہے…',
  'Your check-in companion': 'آپ کی چیک اِن ساتھی',
  'Take me to': 'مجھے لے جائیں',
  'Dismiss': 'بند کریں',
  'How have I been feeling this week?': 'مجھے ہر ہفتے میں کیسا محسوس ہوتا ہے؟',
  'A quick check-in on my sleep and stress':
      'نیند اور ذہنی دباؤ پر فوری چیک اِن',
  'I want to journal about today': 'آج کے بارے میں ڈائری لکھنا چاہتی ہوں',

  // -- Diary: today's page + day headers + refresh feedback --
  "Today's Diary": 'آج کی ڈائری',
  'Write': 'لکھیں',
  'Nothing written yet today': 'آج اِس وقت کچھ نہیں لکھا گیا',
  '1 story written today': 'آج ایک واقعہ لکھا گیا',
  'Diary updated from your account': 'ڈائری آپ کے اکاؤنٹ سے تازہ کاری ہو گئی',
  "You're all caught up": 'آپ بالکل اپ ٹو ڈیٹ ہیں',
  "Couldn't reach the server -- showing what's saved on this device":
      'سرور سے رابطہ نہیں ہو سکا — اِس ڈیوائس پر محفوظ ڈیٹا دکھایا جا رہا ہے',

  // -- Endo symptom checker (Detection tab) --
  // ('Symptom Checker' and 'Score' already exist earlier in the map.)
  'See my results': 'میرا نتیجہ دیکھیں',
  'Answer all 10 questions to see your result':
      'نتیجہ دیکھنے کے لیے تمام 10 سوالات کا جواب دیں',
  'Worth discussing with a doctor': 'ڈاکٹر سے بات کرنے کے قابل',
  'Some signs — keep tracking': 'کچھ علامات — مسلسل نگرانی کریں',
  'Few typical signs right now': 'اِس وقت کوئی خاص علامت نہیں',
  'Save to my diary': 'میری ڈائری میں محفوظ کریں',
  'Retake check': 'دوبارہ چیک کریں',
  'Tips for your appointment': 'ڈاکٹر کی ملاقات کے لیے مشورے',
  'WHAT YOU REPORTED': 'آپ نے جو بتایا',
  'WHAT TO ASK YOUR DOCTOR': 'ڈاکٹر سے کیا پوچھیں',
  'This checker is educational — it cannot confirm or rule out endometriosis.':
      'یہ چیکر صرف معلوماتی ہے — یہ اینڈومیٹریوسس کی تصدیق یا نفی نہیں کر سکتا۔',
  'Describe where and when the pain hits — especially if it shows up around your period.':
      'بتائیں کہ درد کہاں اور کب لگتا ہے — خاص طور پر اگر یہ ماہواری کے قریب لگے۔',
  'Ask whether a pelvic ultrasound or a gynaecologist referral makes sense for you.':
      'پوچھیں کہ کیا آپ کے لیے پیڑتانی الٹراساؤنڈ یا ماہر نسواں کے پاس بھیجنا درست ہے۔',
  'Ask which pain-relief or hormonal options are safe for your situation.':
      'پوچھیں کہ کون سے درد کم کرنے یا ہارمونل آپشنز آپ کی حالت کے لیے محفوظ ہیں۔',

  'Cycle': 'سائیکل',
  'Ovu': 'بیضہ',
  'Protection': 'تحفظ',
  'Prot': 'تحفظ',
  'Endo': 'اینڈو',
  'Learn': 'سیکھیں',
  'Settings': 'ترتیبات',
  'Set': 'ترتیب',
  'Check-in': 'چیک اِن',
  'Chat': 'چیٹ',
  'THIS WEEK': 'اس ہفتے',
  'LOG TODAY': 'آج درج کریں',
  'TODAY\'S INSIGHT': 'آج کی بصیرت',
  'Menstrual': 'ماہواری',
  'Self-Care During Period': 'ماہواری کے دوران اپنی دیکھ بھال',
  'Tips for managing discomfort and boosting energy':
      'تکلیف کم کرنے اور توانائی بڑھانے کے مشورے',
  'Ovulation': 'بیضہ ریزی',
  'Fertility Window Guide': 'زرخیزی کے دنوں کی رہنمائی',
  'Understanding ovulation and your most fertile days':
      'بیضہ ریزی اور اپنے سب سے زرخیز دنوں کو سمجھیں',
  'Luteal': 'لیوٹیل',
  'Managing Luteal Phase': 'لیوٹیل مرحلے کو سنبھالنا',
  'Nutrition and exercise for this phase': 'اس مرحلے کے لیے غذا اور ورزش',
  'Explore Your Cycle': 'اپنے سائیکل کو جانیں',
  'Learn more about your follicular phase':
      'اپنے فولیکولر مرحلے کے بارے میں مزید جانیں',
  'Learn More': 'مزید جانیں',
  'LAST 30 DAYS': 'پچھلے 30 دن',
  'This is an observation based on your logs, not a diagnosis. If a pattern is affecting your daily life, consider mentioning it to a healthcare professional.':
      'یہ آپ کے اندراجات پر مبنی ایک مشاہدہ ہے، تشخیص نہیں۔ اگر کوئی پیٹرن آپ کی روزمرہ زندگی کو متاثر کر رہا ہو تو کسی ماہرِ صحت سے اس کا ذکر ضرور کریں۔',
  'CYCLE DAY': 'سائیکل کا دن',
  'High': 'زیادہ',
  'Low': 'کم',
  'Fertile window': 'زرخیزی کے دن',
  'NEXT PERIOD': 'اگلی ماہواری',
  'FERTILITY': 'زرخیزی',
  'Period Flow': 'ماہواری کا بہاؤ',
  'Mood': 'موڈ',
  'Symptoms': 'علامات',
  'None': 'کوئی نہیں',
  'No flow today': 'آج کوئی بہاؤ نہیں',
  'Spotting': 'ہلکے دھبے',
  'Very light, occasional drops': 'بہت ہلکا، کبھی کبھار چند قطرے',
  'Light': 'ہلکا',
  'Light flow, pad/tampon change every 4-6 hrs':
      'ہلکا بہاؤ، ہر 4 سے 6 گھنٹے بعد پیڈ/ٹیمپون بدلیں',
  'Medium': 'درمیانہ',
  'Regular flow, change every 3-4 hrs':
      'معمول کا بہاؤ، ہر 3 سے 4 گھنٹے بعد بدلیں',
  'Heavy': 'زیادہ بہاؤ',
  'Heavy flow, change every 1-2 hrs': 'زیادہ بہاؤ، ہر 1 سے 2 گھنٹے بعد بدلیں',
  'Today\'s Flow': 'آج کا بہاؤ',
  'How heavy is your flow today?': 'آج آپ کا بہاؤ کتنا زیادہ ہے؟',
  '😊 Happy': '😊 خوش',
  '😐 Neutral': '😐 نارمل',
  '😢 Sad': '😢 اداس',
  '😠 Irritable': '😠 چڑچڑا',
  '😴 Tired': '😴 تھکاوٹ',
  '😰 Anxious': '😰 پریشان',
  'How are you feeling?': 'آپ کیسا محسوس کر رہی ہیں؟',
  'Cramps': 'پیٹ میں اینٹھن',
  'Headache': 'سر درد',
  'Bloating': 'پیٹ پھولنا',
  'Fatigue': 'تھکاوٹ',
  'Nausea': 'متلی',
  'Back Pain': 'کمر درد',
  'Breast Tenderness': 'چھاتی میں حساسیت',
  'Acne': 'مہاسے',
  'Log Symptoms': 'علامات درج کریں',
  'Symptoms saved': 'علامات محفوظ ہو گئیں',
  'Save': 'محفوظ کریں',
  'Follicular': 'فولیکولر',
  'Track your cycle regularly to get personalized insights about each phase.':
      'ہر مرحلے کے بارے میں ذاتی معلومات کے لیے اپنا سائیکل باقاعدگی سے درج کریں۔',
  'FERTILITY WINDOW': 'زرخیزی کی مدت',
  'CYCLE PHASES': 'سائیکل کے مراحل',
  'CURRENT FERTILITY LEVEL': 'موجودہ زرخیزی کی سطح',
  'Peak Fertile': 'زرخیزی عروج پر',
  'Active': 'فعال',
  'Fertile now': 'ابھی زرخیز',
  'days this cycle': 'دن اس سائیکل میں',
  'OVULATION DAY': 'بیضہ ریزی کا دن',
  'Today': 'آج',
  'Passed': 'گزر گیا',
  'FERTILE WINDOW': 'زرخیزی کی مدت',
  'CURRENT PHASE': 'موجودہ مرحلہ',
  'Cycle Data': 'سائیکل کا ڈیٹا',
  'LAST PERIOD': 'آخری ماہواری',
  'Start date': 'شروع ہونے کی تاریخ',
  'CYCLE LENGTH': 'سائیکل کی لمبائی',
  'Average cycle length': 'سائیکل کی اوسط لمبائی',
  'PERIOD DURATION': 'ماہواری کا دورانیہ',
  'Average period length': 'ماہواری کی اوسط مدت',
  'Changes here update your predictions immediately across the app.':
      'یہاں کی تبدیلیاں پوری ایپ میں آپ کی پیش گوئیوں کو فوراً اپ ڈیٹ کر دیتی ہیں۔',
  'Your Name': 'آپ کا نام',
  'HEALTH': 'صحت',
  'My Health Diary': 'میری صحت کی ڈائری',
  'View': 'دیکھیں',
  'CYCLE SETTINGS': 'سائیکل کی ترتیبات',
  'Edit': 'تبدیل کریں',
  'Manage': 'منظم کریں',
  'ABOUT': 'ایپ کے بارے میں',
  'About Wellness Saheli': 'ویلنس سہیلی کے بارے میں',
  'Terms & Privacy': 'شرائط اور رازداری',
  'Rate the App': 'ایپ کو ریٹ کریں',
  'Edit Profile': 'پروفائل میں ترمیم',
  'Edit Name': 'نام تبدیل کریں',
  'Enter your name': 'اپنا نام درج کریں',
  'Reminders': 'یاد دہانیاں',
  'Log Out': 'لاگ آؤٹ',
  'Are you sure you want to log out?': 'کیا آپ واقعی لاگ آؤٹ کرنا چاہتی ہیں؟',
  'Close': 'بند کریں',
  'Cancel': 'منسوخ کریں',
  'More': 'مزید',
  'Saheli noticed': 'سہیلی نے دیکھا',
  "See this week's insights": 'اس ہفتے کی معلومات دیکھیں',
  'Looking…': 'دیکھ رہی ہوں…',
  'Try again': 'دوبارہ کوشش کریں',
  'Make a report for your doctor': 'اپنے ڈاکٹر کے لیے رپورٹ بنائیں',
  'Sends Saheli a summary of your logs (counts and patterns), never your diary or name.':
      'سہیلی کو آپ کے اندراجات کا خلاصہ بھیجتا ہے، کبھی آپ کی ڈائری یا نام نہیں۔',
  'App lock': 'ایپ لاک',
  'On': 'آن',
  'Off': 'آف',
  'Enter your PIN': 'اپنا پن درج کریں',
  'Forgot PIN?': 'پن بھول گئیں؟',
  'Wrong PIN. Try again.': 'غلط پن۔ دوبارہ کوشش کریں۔',
  'Choose a 4-digit PIN': '4 ہندسوں کا پن چنیں',
  'Enter it again': 'دوبارہ درج کریں',
  'Enter your current PIN': 'اپنا موجودہ پن درج کریں',
  'Lock with a PIN': 'پن سے لاک کریں',
  'Change PIN': 'پن تبدیل کریں',
  'Doctor report': 'ڈاکٹر رپورٹ',
  'Create and share PDF': 'پی ڈی ایف بنائیں اور شیئر کریں',
  'Past chats': 'پچھلی چیٹس',
  'Log period start?': 'ماہواری کا آغاز درج کریں؟',
  'Log period': 'ماہواری درج کریں',
  'Unmark this day?': 'اس دن کا نشان ہٹائیں؟',
  'Unmark': 'نشان ہٹائیں',
  "You can't log a period start in the future.":
      'آپ مستقبل کی تاریخ پر ماہواری کا آغاز درج نہیں کر سکتیں۔',
  'First day of your last period': 'آپ کی پچھلی ماہواری کا پہلا دن',
  'Please enter both email and password.':
      'براہِ کرم ای میل اور پاس ورڈ دونوں درج کریں۔',
  'Please enter a valid email address.':
      'براہِ کرم درست ای میل ایڈریس درج کریں۔',
  'Welcome back. Sign in to continue.':
      'خوش آمدید۔ جاری رکھنے کے لیے سائن اِن کریں۔',
  'Email': 'ای میل',
  'Password': 'پاس ورڈ',
  'Enter your password': 'اپنا پاس ورڈ درج کریں',
  'Forgot password?': 'پاس ورڈ بھول گئیں؟',
  'Sign In': 'سائن اِن',
  'Don\'t have an account? ': 'اکاؤنٹ نہیں ہے؟ ',
  'Sign Up': 'سائن اپ',
  'Please fill in all fields.': 'براہِ کرم تمام خانے پُر کریں۔',
  'Password must be at least 8 characters.':
      'پاس ورڈ کم از کم 8 حروف کا ہونا چاہیے۔',
  'Passwords do not match.': 'پاس ورڈ آپس میں نہیں ملتے۔',
  'Create Account': 'اکاؤنٹ بنائیں',
  'Join Wellness Saheli to start tracking your cycle.':
      'اپنا سائیکل درج کرنا شروع کرنے کے لیے ویلنس سہیلی میں شامل ہوں۔',
  'Name': 'نام',
  'Your name': 'آپ کا نام',
  'At least 8 characters': 'کم از کم 8 حروف',
  'Confirm Password': 'پاس ورڈ کی تصدیق',
  'Re-enter your password': 'پاس ورڈ دوبارہ درج کریں',
  'Already have an account? ': 'پہلے سے اکاؤنٹ ہے؟ ',
  'Your wellness companion': 'آپ کی صحت کی سہیلی',
  'New chat': 'نئی چیٹ',
  'Voice input isn\'t available in this browser. Try Chrome or Edge.':
      'اس براؤزر میں آواز سے ان پٹ دستیاب نہیں۔ Chrome یا Edge آزمائیں۔',
  'Could not read that file. Try again.':
      'وہ فائل پڑھی نہیں جا سکی۔ دوبارہ کوشش کریں۔',
  'Chats': 'چیٹس',
  'No past chats yet.': 'ابھی تک کوئی پرانی چیٹ نہیں۔',
  'Couldn\'t reach the check-in assistant. Please try again.':
      'چیک اِن اسسٹنٹ سے رابطہ نہیں ہو سکا۔ براہِ کرم دوبارہ کوشش کریں۔',
  'Please sign in to use AI Check-in.':
      'AI چیک اِن استعمال کرنے کے لیے براہِ کرم سائن اِن کریں۔',
  'Your session expired. Please sign in again.':
      'آپ کا سیشن ختم ہو گیا۔ براہِ کرم دوبارہ سائن اِن کریں۔',
  'Saheli': 'سہیلی',
  'This may need urgent medical care':
      'اس کے لیے فوری طبی امداد درکار ہو سکتی ہے',
  'What you\'ve described could be a medical emergency. Please seek in-person medical attention now -- an emergency room or urgent care -- rather than continuing to rely on this chat.':
      'آپ نے جو بیان کیا وہ طبی ایمرجنسی ہو سکتی ہے۔ براہِ کرم اس چیٹ پر انحصار کرنے کے بجائے ابھی خود جا کر طبی مدد حاصل کریں — ایمرجنسی روم یا فوری طبی مرکز۔',
  'You matter, and support is available': 'آپ اہم ہیں، اور مدد موجود ہے',
  'If things feel like too much right now, please consider reaching out to a crisis helpline in your area, or to someone you trust.':
      'اگر اس وقت سب کچھ بہت زیادہ محسوس ہو رہا ہے تو براہِ کرم اپنے علاقے کی کسی بحرانی ہیلپ لائن سے یا کسی قابلِ اعتماد شخص سے رابطہ کرنے پر غور کریں۔',
  'Befrienders Worldwide (befrienders.org) lists crisis lines by country.':
      'Befrienders Worldwide (befrienders.org) ملک کے لحاظ سے بحرانی ہیلپ لائنز کی فہرست دیتا ہے۔',
  // -- Diary: gentle support card after a heavy entry --
  'Umang (Pakistan): free, confidential helpline 0311 7786264':
      'اُمنگ (پاکستان): مفت اور رازدارانہ ہیلپ لائن 0311 7786264',
  'Find A Helpline lists free support lines in Pakistan.':
      'Find A Helpline پاکستان میں مفت سپورٹ لائنز کی فہرست دیتا ہے۔',
  "Thank you for writing this down. It sounds like today has been really heavy, and you don't have to carry it alone.":
      'یہ لکھنے کا شکریہ۔ لگتا ہے آج کا دن بہت بھاری رہا ہے، اور آپ کو یہ بوجھ اکیلے نہیں اٹھانا۔',
  'Talking to someone you trust, or to a free helpline, can help.':
      'کسی قابلِ اعتماد شخص سے یا کسی مفت ہیلپ لائن سے بات کرنا مددگار ہو سکتا ہے۔',
  "Your entry is saved and stays private. This note is only shown to you.":
      'آپ کی تحریر محفوظ ہے اور نجی رہے گی۔ یہ پیغام صرف آپ کو دکھایا جا رہا ہے۔',
  'Thank you': 'شکریہ',
  'PCOS Detection': 'PCOS کی جانچ',
  'Contraception & Protection': 'مانع حمل اور تحفظ',
  'Take me there': 'مجھے وہاں لے چلیں',
  'Attach a photo or document': 'تصویر یا دستاویز منسلک کریں',
  'Listening…': 'سن رہی ہوں…',
  'Message Saheli…': 'سہیلی کو پیغام لکھیں…',
  'Stop recording': 'ریکارڈنگ روکیں',
  'Voice message': 'صوتی پیغام',
  'Voice input not supported in this browser':
      'اس براؤزر میں آواز سے ان پٹ سپورٹ نہیں ہے',
  'Hi -- I\'m here to check in on how you\'ve really been. Take your time, there\'s no rush. How have you been feeling lately, overall?':
      'ہائے — میں یہ جاننے کے لیے یہاں ہوں کہ آپ واقعی کیسی رہی ہیں۔ اپنا وقت لیں، کوئی جلدی نہیں۔ حال ہی میں آپ مجموعی طور پر کیسا محسوس کر رہی ہیں؟',
  'Data & Privacy': 'ڈیٹا اور رازداری',
  'What We Store': 'ہم کیا محفوظ کرتے ہیں',
  'What Is Sent to Our Server': 'ہمارے سرور کو کیا بھیجا جاتا ہے',
  'Account & Login': 'اکاؤنٹ اور لاگ اِن',
  'What We Don\'t Do': 'ہم کیا نہیں کرتے',
  'Why We Ask for This Data': 'ہم یہ ڈیٹا کیوں مانگتے ہیں',
  'Your Control': 'آپ کا اختیار',
  'If You Share Your Device': 'اگر آپ اپنا ڈیوائس شیئر کرتی ہیں',
  'How Your Data Is Protected': 'آپ کا ڈیٹا کیسے محفوظ رہتا ہے',
  'Your health data is encrypted on this phone, with a key kept in the phone\'s own secure storage. The copy on the Wellness Saheli server is encrypted too, and everything sent between them uses a secure connection. The server holds the key to its own copy, because it needs to read it to keep your devices in step.':
      'آپ کا صحت کا ڈیٹا اس فون پر خفیہ (encrypted) شکل میں محفوظ ہوتا ہے، اور اس کی کلید فون کی اپنی محفوظ اسٹوریج میں رہتی ہے۔ Wellness Saheli کے سرور پر موجود کاپی بھی خفیہ شکل میں ہوتی ہے، اور دونوں کے درمیان ہر چیز محفوظ کنکشن کے ذریعے بھیجی جاتی ہے۔ سرور کے پاس اپنی کاپی کی کلید ہوتی ہے، کیونکہ آپ کے تمام ڈیوائسز پر ڈیٹا ایک جیسا رکھنے کے لیے اسے یہ کاپی پڑھنی پڑتی ہے۔',
  'AI & Diary Privacy': 'AI اور ڈائری کی رازداری',
  'Control what Saheli AI is allowed to remember and read about you.':
      'طے کریں کہ سہیلی AI آپ کے بارے میں کیا یاد رکھ سکتی اور پڑھ سکتی ہے۔',
  'AI can read my diary': 'AI میری ڈائری پڑھ سکتی ہے',
  'When on, Saheli AI may reference your diary entries during check-ins to give more relevant guidance. Off by default.':
      'جب یہ آن ہو تو سہیلی AI چیک اِن کے دوران زیادہ مفید رہنمائی کے لیے آپ کی ڈائری کے اندراجات کا حوالہ لے سکتی ہے۔ ڈیفالٹ طور پر آف ہے۔',
  'AI remembers past conversations': 'AI پچھلی گفتگو یاد رکھتی ہے',
  'When off, every check-in starts fresh with no memory of earlier conversations.':
      'جب یہ آف ہو تو ہر چیک اِن نئے سرے سے شروع ہوتا ہے اور پچھلی گفتگو یاد نہیں رکھی جاتی۔',
  'Clear AI memory': 'AI کی یادداشت مٹائیں',
  'Delete diary entries': 'ڈائری کے اندراجات حذف کریں',
  'Clear AI conversation memory?': 'AI گفتگو کی یادداشت مٹائیں؟',
  'This deletes every past check-in conversation Saheli AI has recorded. It does not affect your diary entries, PCOS checks, or contraception history. This can\'t be undone.':
      'یہ سہیلی AI کی ریکارڈ کی ہوئی ہر پچھلی چیک اِن گفتگو حذف کر دیتا ہے۔ اس سے آپ کی ڈائری کے اندراجات، PCOS چیک یا مانع حمل کی تاریخ پر کوئی اثر نہیں پڑتا۔ یہ عمل واپس نہیں ہو سکتا۔',
  'Clear memory': 'یادداشت مٹائیں',
  'AI conversation memory cleared': 'AI گفتگو کی یادداشت مٹا دی گئی',
  'Delete all diary entries?': 'ڈائری کے تمام اندراجات حذف کریں؟',
  'This permanently deletes everything you\'ve written in your diary. It does not affect your cycle logs, PCOS checks, or AI conversation history. This can\'t be undone.':
      'یہ آپ کی ڈائری میں لکھا ہوا سب کچھ مستقل طور پر حذف کر دیتا ہے۔ اس سے آپ کے سائیکل کے اندراجات، PCOS چیک یا AI گفتگو کی تاریخ پر اثر نہیں پڑتا۔ یہ عمل واپس نہیں ہو سکتا۔',
  'Delete entries': 'اندراجات حذف کریں',
  'All diary entries deleted': 'ڈائری کے تمام اندراجات حذف ہو گئے',
  'About': 'تعارف',
  'Version 1.0.0': 'ورژن 1.0.0',
  'Our Mission': 'ہمارا مقصد',
  'What You Can Do': 'آپ کیا کر سکتی ہیں',
  'Why We Built This': 'ہم نے یہ کیوں بنایا',
  'A Note on Medical Advice': 'طبی مشورے کے بارے میں ایک نوٹ',
  'Made with care, for anyone who has ever wished their body came with an instruction manual.':
      'محبت اور خیال سے بنائی گئی، ہر اس شخص کے لیے جس نے کبھی چاہا کہ اس کے جسم کے ساتھ ہدایات کی کتاب بھی آتی۔',
  'Last updated: July 2026': 'آخری اپ ڈیٹ: جولائی 2026',
  '1. Not Medical Advice': '1. طبی مشورہ نہیں',
  '2. Your Data': '2. آپ کا ڈیٹا',
  '3. Acceptable Use': '3. قابلِ قبول استعمال',
  '4. Accuracy & Limitations': '4. درستگی اور حدود',
  '5. Changes to These Terms': '5. ان شرائط میں تبدیلیاں',
  '6. Contact': '6. رابطہ',
  'Diary': 'ڈائری',
  'PCOS checks': 'PCOS چیک',
  'Methods logged': 'درج شدہ طریقے',
  'Cycle entries': 'سائیکل کے اندراجات',
  'Eligibility checks': 'اہلیت کی جانچ',
  'AI check-ins': 'AI چیک اِن',
  'Timeline': 'ٹائم لائن',
  'Profile': 'پروفائل',
  'Your diary is empty — for now': 'آپ کی ڈائری ابھی خالی ہے',
  'PCOS checks, protection method changes, cycle logs, and AI check-ins will show up here automatically as you use the app.':
      'ایپ استعمال کرتے ہی PCOS چیک، مانع حمل کے طریقوں میں تبدیلیاں، سائیکل کے اندراجات اور AI چیک اِن خود بخود یہاں نظر آئیں گے۔',
  'Demographics': 'بنیادی معلومات',
  'Age': 'عمر',
  'Weight': 'وزن',
  'Height': 'قد',
  'Marital Status': 'ازدواجی حیثیت',
  'Lifestyle': 'طرزِ زندگی',
  'Regular Exercise': 'باقاعدہ ورزش',
  'Exercise Frequency': 'ورزش کی تعداد',
  'Diet Quality': 'غذا کا معیار',
  'Frequent Fast Food': 'اکثر فاسٹ فوڈ',
  'Avg Sleep': 'اوسط نیند',
  'Notes': 'نوٹس',
  'Reproductive Health': 'تولیدی صحت',
  'Cycle Regularity': 'سائیکل کی باقاعدگی',
  'Cycle Length': 'سائیکل کی لمبائی',
  'Current Method': 'موجودہ طریقہ',
  'Wellbeing (self-reported)': 'فلاح و بہبود (خود بتائی گئی)',
  'Stress Level (1-5)': 'ذہنی دباؤ کی سطح (1-5)',
  'Last Check-in': 'آخری چیک اِن',
  'Not set': 'طے نہیں',
  'Yes': 'ہاں',
  'No': 'نہیں',
  'You said': 'آپ نے کہا',
  'Saheli AI': 'سہیلی AI',
  'Method logged': 'طریقہ درج ہو گیا',
  'Logged as a period day': 'ماہواری کے دن کے طور پر درج',
  'Flow logged': 'بہاؤ درج ہو گیا',
  'Logged from your cycle calendar': 'آپ کے سائیکل کیلنڈر سے درج',
  'Symptoms logged': 'علامات درج ہو گئیں',
  'no pcos': 'PCOS نہیں',
  'Write in your diary': 'اپنی ڈائری میں لکھیں',
  'Write freely -- this is just for you.':
      'آزادی سے لکھیں — یہ صرف آپ کے لیے ہے۔',
  'What\'s on your mind today?': 'آج آپ کے ذہن میں کیا ہے؟',
  'MOOD (OPTIONAL)': 'موڈ (اختیاری)',
  'SYMPTOMS (OPTIONAL)': 'علامات (اختیاری)',
  'Saved to your diary': 'آپ کی ڈائری میں محفوظ ہو گیا',
  'This is just for you — a quick, private note to yourself. Nothing here is a diagnosis.':
      'یہ صرف آپ کے لیے ہے — اپنے لیے ایک مختصر، نجی نوٹ۔ یہاں کچھ بھی تشخیص نہیں ہے۔',
  'Stress level': 'ذہنی دباؤ کی سطح',
  'Anything on your mind? (optional)': 'ذہن میں کچھ ہے؟ (اختیاری)',
  'Check-in saved to your diary': 'چیک اِن آپ کی ڈائری میں محفوظ ہو گیا',
  'Good morning': 'صبح بخیر',
  'Good afternoon': 'دوپہر بخیر',
  'Good evening': 'شام بخیر',
  'Things have seemed heavy lately -- want to talk? 💛':
      'حال ہی میں سب کچھ بھاری لگ رہا ہے — بات کرنا چاہیں گی؟ 💛',
  'It\'s been a while -- how have you really been? ✨':
      'کافی وقت ہو گیا — آپ واقعی کیسی ہیں؟ ✨',
  'Haven\'t met yet -- I\'d love to get to know you 🌸':
      'ابھی ملاقات نہیں ہوئی — میں آپ کو جاننا چاہوں گی 🌸',
  'Starting your day strong? 🌸': 'دن کی اچھی شروعات ہو رہی ہے؟ 🌸',
  'How\'s your day been? ✨': 'آپ کا دن کیسا رہا؟ ✨',
  'Time to check in? 🌙': 'چیک اِن کا وقت ہو گیا؟ 🌙',
  'How are you feeling today? ✨': 'آج آپ کیسا محسوس کر رہی ہیں؟ ✨',
  'Your personal health companion': 'آپ کی ذاتی صحت کی ساتھی',
  'Talk to Saheli': 'سہیلی سے بات کریں',
  'Suggested by Saheli': 'سہیلی کی تجویز',
  'Anatomy': 'جسمانی ساخت',
  'Reproductive system basics': 'تولیدی نظام کی بنیادی باتیں',
  'What are the main internal reproductive organs?':
      'اندرونی تولیدی اعضا کون سے ہیں؟',
  'What does the vagina actually do?': 'اندام نہانی دراصل کیا کام کرتی ہے؟',
  'What is the hymen?': 'ہائمن کیا ہے؟',
  'Hormones': 'ہارمونز',
  'How they affect your cycle': 'یہ آپ کے سائیکل پر کیسے اثر ڈالتے ہیں',
  'What hormones control my cycle?':
      'میرے سائیکل کو کون سے ہارمونز کنٹرول کرتے ہیں؟',
  'Why do I feel different in each phase?':
      'ہر مرحلے میں مجھے مختلف کیوں محسوس ہوتا ہے؟',
  'Can hormone levels be tested?': 'کیا ہارمون کی سطح کا ٹیسٹ ہو سکتا ہے؟',
  'STIs': 'جنسی طور پر منتقل ہونے والے انفیکشن (STIs)',
  'Common infections & prevention': 'عام انفیکشن اور بچاؤ',
  'How are STIs usually transmitted?': 'STIs عموماً کیسے منتقل ہوتے ہیں؟',
  'Can you have an STI with no symptoms?':
      'کیا بغیر علامات کے بھی STI ہو سکتا ہے؟',
  'How can risk be reduced?': 'خطرہ کیسے کم کیا جا سکتا ہے؟',
  'Menstruation': 'ماہواری',
  'What\'s normal, what\'s not': 'کیا معمول ہے اور کیا نہیں',
  'What counts as a "normal" cycle?': '"نارمل" سائیکل کسے کہتے ہیں؟',
  'When is bleeding considered too heavy?':
      'خون کا بہاؤ کب بہت زیادہ سمجھا جاتا ہے؟',
  'Is period pain always normal?': 'کیا ماہواری کا درد ہمیشہ معمول کی بات ہے؟',
  'Myths': 'غلط فہمیاں',
  'Debunking common myths': 'عام غلط فہمیوں کی حقیقت',
  'Myth: You can\'t get pregnant during your period.':
      'غلط فہمی: ماہواری کے دوران حمل نہیں ٹھہر سکتا۔',
  'Myth: Irregular periods always mean something is wrong.':
      'غلط فہمی: بے قاعدہ ماہواری کا مطلب ہمیشہ کوئی خرابی ہوتا ہے۔',
  'Myth: You lose a lot of blood during your period.':
      'غلط فہمی: ماہواری میں بہت زیادہ خون ضائع ہوتا ہے۔',
  'TOPICS': 'موضوعات',
  'Reproductive Anatomy': 'تولیدی جسمانی ساخت',
  'Information': 'معلومات',
  'Detection': 'جانچ',
  'WHAT IS ENDOMETRIOSIS?': 'اینڈومیٹریوسس کیا ہے؟',
  'Overview': 'جائزہ',
  'SYMPTOMS': 'علامات',
  'Common Symptoms': 'عام علامات',
  'How endometriosis presents': 'اینڈومیٹریوسس کیسے ظاہر ہوتا ہے',
  'Dysmenorrhoea': 'ماہواری کا شدید درد',
  'Dyspareunia': 'ہم بستری کے دوران درد',
  'Pain during or after sexual intercourse, particularly deep penetration.':
      'جنسی تعلق کے دوران یا بعد میں درد، خاص طور پر گہرائی میں۔',
  'Chronic pelvic pain': 'پیڑو کا دائمی درد',
  'Persistent lower abdominal pain outside of periods.':
      'ماہواری کے علاوہ پیٹ کے نچلے حصے میں مسلسل درد۔',
  'Bowel & bladder symptoms': 'آنت اور مثانے کی علامات',
  'Pain during bowel movements or urination, especially during menstruation.':
      'پاخانے یا پیشاب کے دوران درد، خاص طور پر ماہواری کے دوران۔',
  'Infertility': 'بانجھ پن',
  'Present in up to 50% of people with endometriosis, often the first presenting complaint.':
      'اینڈومیٹریوسس کے 50 فیصد تک مریضوں میں پایا جاتا ہے اور اکثر پہلی شکایت یہی ہوتی ہے۔',
  'Severe period pain': 'ماہواری کا شدید درد',
  'Painful sex': 'تکلیف دہ جنسی تعلق',
  'DIAGNOSIS': 'تشخیص',
  'Stages & Diagnosis': 'مراحل اور تشخیص',
  'Classification and how it is confirmed': 'درجہ بندی اور تصدیق کیسے ہوتی ہے',
  'Definitive diagnosis': 'حتمی تشخیص',
  'Laparoscopy (gold standard)': 'لیپروسکوپی (بہترین معیار)',
  'Ultrasound': 'الٹراساؤنڈ',
  'MRI': 'ایم آر آئی',
  'TREATMENT': 'علاج',
  'Medical & Surgical Options': 'طبی اور جراحی کے اختیارات',
  'Managing pain and fertility': 'درد اور زرخیزی کا انتظام',
  'Hormonal therapies': 'ہارمونل علاج',
  'Pain management': 'درد کا انتظام',
  'Surgery': 'سرجری',
  'OCP / progestogens': 'مانع حمل گولیاں / پروجیسٹوجنز',
  'Excision surgery': 'ایکسیژن سرجری',
  'GnRH agonists': 'GnRH ایگونسٹس',
  'NSAIDs': 'NSAIDs (درد کم کرنے والی دوائیں)',
  'Symptom Checker': 'علامات کی جانچ',
  'Endometriosis Guide': 'اینڈومیٹریوسس گائیڈ',
  'Anticonvulsant therapy': 'مرگی کی دواؤں کا علاج',
  'Antimicrobial therapy': 'جراثیم کش دواؤں کا علاج',
  'Antiretroviral Therapy': 'اینٹی ریٹرو وائرل علاج',
  'Benign ovarian tumours': 'بیضہ دانی کی غیر سرطانی رسولیاں',
  'Blood pressure measurement unavailable': 'بلڈ پریشر ناپنا ممکن نہیں',
  'Breast Disease': 'چھاتی کی بیماری',
  'Breastfeeding': 'دودھ پلانا',
  'Cardiovascular disease': 'دل اور خون کی نالیوں کی بیماری',
  'Cardiovascular risk factors': 'دل کی بیماری کے خطرے کے عوامل',
  'Cervical conditions': 'بچہ دانی کے منہ کی کیفیات',
  'Cirrhosis': 'جگر کا سکڑ جانا (سروسس)',
  'Diabetes': 'ذیابیطس',
  'Endometrial cancer': 'بچہ دانی کی اندرونی تہہ کا کینسر',
  'Endometriosis': 'اینڈومیٹریوسس',
  'Epilepsy': 'مرگی',
  'Gall bladder disease': 'پتے کی بیماری',
  'Gestational trophoblastic disease': 'حمل سے متعلق ٹرافوبلاسٹک بیماری',
  'Headaches': 'سر درد',
  'History of cholestasis': 'پتے کے بہاؤ کی رکاوٹ کی تاریخ',
  'History of DVT/PE (blood clots)': 'خون کے لوتھڑوں (DVT/PE) کی تاریخ',
  'History of high blood pressure in pregnancy':
      'حمل میں بلند فشارِ خون کی تاریخ',
  'History of pelvic surgery': 'پیڑو کی سرجری کی تاریخ',
  'HIV': 'ایچ آئی وی (HIV)',
  'Hypertension': 'بلند فشارِ خون',
  'Iron-deficient anaemia': 'آئرن کی کمی سے خون کی کمی',
  'Known dyslipidaemias': 'معلوم چکنائی کے عوارض',
  'Known thrombogenic mutations': 'خون جمانے والی معلوم جینیاتی تبدیلیاں',
  'Liver tumours': 'جگر کی رسولیاں',
  'Malaria': 'ملیریا',
  'Obesity': 'موٹاپا',
  'Ovarian cancer': 'بیضہ دانی کا کینسر',
  'Parity': 'بچوں کی تعداد',
  'Past ectopic pregnancy': 'ماضی میں رحم سے باہر حمل',
  'Pelvic Inflammatory Disease (PID)': 'پیڑو کی سوزش کی بیماری (PID)',
  'Postpartum (not breastfeeding)': 'زچگی کے بعد (دودھ نہیں پلا رہیں)',
  'Post-abortion': 'اسقاط کے بعد',
  'Pregnancy': 'حمل',
  'Schistosomiasis': 'شسٹوسومیاسس',
  'Severe dysmenorrhoea': 'ماہواری کا شدید درد',
  'Sexually transmitted infections': 'جنسی طور پر منتقل ہونے والے انفیکشن',
  'Sickle cell disease': 'سکل سیل بیماری',
  'Smoking': 'تمباکو نوشی',
  'Stroke': 'فالج',
  'Superficial venous thrombosis': 'سطحی رگوں میں خون کا جماؤ',
  'Systemic lupus erythematosus (SLE)': 'سسٹمک لیوپس (SLE)',
  'Thalassaemia': 'تھیلیسیمیا',
  'Thyroid disorders': 'تھائرائیڈ کے مسائل',
  'Tuberculosis': 'ٹی بی (تپ دق)',
  'Unexplained vaginal bleeding': 'بلا وجہ اندام نہانی سے خون آنا',
  'Uterine fibroids': 'بچہ دانی کے ریشے دار گومڑ (فائبرائیڈز)',
  'Vaginal bleeding pattern': 'اندام نہانی سے خون آنے کا انداز',
  'Valvular heart disease': 'دل کے والو کی بیماری',
  'Varicose veins': 'پھولی ہوئی رگیں',
  'Viral hepatitis': 'وائرل ہیپاٹائٹس',
  'Menarche to < 18 years and ≥ 30 kg/m² BMI':
      'پہلی ماہواری سے 18 سال سے کم اور BMI ≥ 30 kg/m²',
  'Ovarian cancer — initiation': 'بیضہ دانی کا کینسر — آغاز',
  'Ovarian cancer — continuation': 'بیضہ دانی کا کینسر — تسلسل',
  'Nulliparous': 'جس کے ہاں کوئی بچہ نہیں ہوا',
  'Parous': 'جس کے ہاں بچے ہو چکے ہیں',
  'Past PID, without subsequent pregnancy':
      'ماضی میں PID، بعد میں حمل نہیں ہوا',
  'Past PID, with subsequent pregnancy': 'ماضی میں PID، بعد میں حمل ہوا',
  'Current PID': 'موجودہ PID',
  '48 hours to < 4 weeks postpartum, not breastfeeding':
      'زچگی کے 48 گھنٹے سے 4 ہفتے سے کم، دودھ نہیں پلا رہیں',
  '4 to < 6 weeks postpartum, not breastfeeding':
      'زچگی کے 4 سے 6 ہفتے سے کم، دودھ نہیں پلا رہیں',
  '≥ 6 weeks postpartum, not breastfeeding':
      'زچگی کے 6 ہفتے یا اس سے زیادہ، دودھ نہیں پلا رہیں',
  'Postpartum, with risk factors for VTE':
      'زچگی کے بعد، خون جمنے (VTE) کے خطرے کے عوامل کے ساتھ',
  'Postpartum, puerperal sepsis': 'زچگی کے بعد، زچگی کا سیپسس',
  'Post-abortion, first trimester': 'اسقاط کے بعد، پہلی سہ ماہی',
  'Post-abortion, second trimester': 'اسقاط کے بعد، دوسری سہ ماہی',
  'Post-abortion, immediately post septic abortion':
      'اسقاط کے بعد، انفیکشن والے اسقاط کے فوراً بعد',
  'Schistosomiasis, uncomplicated': 'شسٹوسومیاسس، بغیر پیچیدگی',
  'Schistosomiasis, fibrosis of the liver': 'شسٹوسومیاسس، جگر میں ریشہ بننا',
  'Vaginitis (excluding Trichomonas vaginalis and bacterial vaginosis)':
      'اندام نہانی کی سوزش (ٹرائیکومونیاس اور بیکٹیریل وجائنوسس کے علاوہ)',
  'Increased risk of STIs': 'STIs کا بڑھا ہوا خطرہ',
  'Age ≥ 35, < 15 cigarettes/day': 'عمر ≥ 35، روزانہ 15 سے کم سگریٹ',
  'Age ≥ 35, ≥ 15 cigarettes/day': 'عمر ≥ 35، روزانہ 15 یا زیادہ سگریٹ',
  'SLE with severe thrombocytopenia': 'SLE اور پلیٹلیٹس کی شدید کمی',
  'SLE on immunosuppressive treatment': 'SLE، مدافعت دبانے والے علاج پر',
  'SLE, none of the above': 'SLE، مندرجہ بالا میں سے کوئی نہیں',
  'Simple goitre': 'سادہ گلہڑ',
  'Hyperthyroid': 'تھائرائیڈ کی زیادتی',
  'Hypothyroid': 'تھائرائیڈ کی کمی',
  'Tuberculosis, non-pelvic': 'ٹی بی، پیڑو کے علاوہ',
  'Tuberculosis, pelvic': 'ٹی بی، پیڑو کی',
  'Elevated blood pressure: systolic 140–159 or diastolic 90–99 mmHg':
      'بلند فشارِ خون: سسٹولک 140–159 یا ڈائسٹولک 90–99 mmHg',
  'Elevated blood pressure: systolic ≥ 160 or diastolic ≥ 100 mmHg':
      'بلند فشارِ خون: سسٹولک ≥ 160 یا ڈائسٹولک ≥ 100 mmHg',
  'Hypertension with vascular disease': 'بلند فشارِ خون اور رگوں کی بیماری',
  'Migraine without aura, age < 35': 'بغیر اورا کے آدھے سر کا درد، عمر < 35',
  'Migraine without aura, age ≥ 35': 'بغیر اورا کے آدھے سر کا درد، عمر ≥ 35',
  'Non-migranous headache': 'آدھے سر کے درد کے علاوہ سر درد',
  'History of cholestasis, past OC-related':
      'پتے کے بہاؤ کی رکاوٹ کی تاریخ، ماضی میں گولیوں سے متعلق',
  'Symptomatic, treated by cholecystectomy':
      'علامات کے ساتھ، پتے کے آپریشن سے علاج',
  'Symptomatic, medically treated': 'علامات کے ساتھ، دواؤں سے علاج',
  'Symptomatic, current': 'علامات کے ساتھ، موجودہ',
  'Asymptomatic': 'بغیر علامات',
  'Decreasing or undetectable β-hCG levels':
      'β-hCG کی سطح کم ہوتی ہوئی یا ناقابلِ پیمائش',
  'Persistently elevated β-hCG levels or malignant disease':
      'β-hCG کی سطح مسلسل بلند یا سرطانی بیماری',
  'Non-insulin dependent': 'انسولین پر منحصر نہیں',
  'Insulin dependent': 'انسولین پر منحصر',
  'Endometrial cancer — initiation': 'بچہ دانی کی اندرونی تہہ کا کینسر — آغاز',
  'Endometrial cancer — continuation':
      'بچہ دانی کی اندرونی تہہ کا کینسر — تسلسل',
  'Cervical cancer (awaiting treatment) — initiation':
      'بچہ دانی کے منہ کا کینسر (علاج کے منتظر) — آغاز',
  'Cervical cancer (awaiting treatment) — continuation':
      'بچہ دانی کے منہ کا کینسر (علاج کے منتظر) — تسلسل',
  'Nucleoside reverse transcriptase inhibitors (NRTIs)':
      'نیوکلیوسائیڈ ریورس ٹرانسکرپٹیس انہیبیٹرز (NRTIs)',
  'Non-nucleoside reverse transcriptase inhibitors (NNRTIs)':
      'نان نیوکلیوسائیڈ ریورس ٹرانسکرپٹیس انہیبیٹرز (NNRTIs)',
  'Protease inhibitors (PIs)': 'پروٹییز انہیبیٹرز (PIs)',
  'Integrase inhibitors': 'انٹیگریز انہیبیٹرز',
  'Integrase Inhibitors': 'انٹیگریز انہیبیٹرز',
  'Breast cancer': 'چھاتی کا کینسر',
  'Undiagnosed mass': 'غیر تشخیص شدہ گلٹی',
  'Benign breast disease': 'چھاتی کی غیر سرطانی بیماری',
  'Family history of cancer': 'خاندان میں کینسر کی تاریخ',
  'Current': 'موجودہ',
  'Past and no evidence of current disease for 5 years':
      'ماضی میں، اور 5 سال سے بیماری کا کوئی ثبوت نہیں',
  'Combined oral contraceptives': 'مشترکہ منہ سے لی جانے والی مانع حمل گولیاں',
  'Obesity* (BMI ≥30 kg/m2)': 'موٹاپا* (BMI ≥30 kg/m2)',
  'Migraine': 'آدھے سر کا درد (مائیگرین)',
  'Severe liver disease (including jaundice)':
      'جگر کی شدید بیماری (یرقان سمیت)',
  'Repeated emergency contraceptive pill use':
      'ہنگامی مانع حمل گولی کا بار بار استعمال',
  'Rape': 'جنسی زیادتی',
  'Levonorgestrel': 'لیوونورجسٹریل',
  'Ulipristal acetate': 'یولیپرسٹل ایسیٹیٹ',
  'Copper intrauterine device': 'کاپر کا رحمی آلہ',
  'Rape (high risk of STI)': 'جنسی زیادتی (STI کا زیادہ خطرہ)',
  'Rape (low risk of STI)': 'جنسی زیادتی (STI کا کم خطرہ)',
  'Abacavir': 'ابیکاویر',
  'Tenofovir': 'ٹینوفوویر',
  'Zidovudine': 'زیڈوویوڈین',
  'Lamivudine': 'لامیووڈین',
  'Didanosine': 'ڈائیڈانوسین',
  'Emtricitabine': 'ایمٹرسٹابین',
  'Stavudine': 'سٹاووڈین',
  'Efavirenz': 'ایفاویرینز',
  'Etravirine': 'ایٹراویرین',
  'Nevirapine': 'نیویراپین',
  'Rilpivirine': 'رلپیویرین',
  'Ritonavir-boosted atazanavir': 'رٹوناویر کے ساتھ اٹازاناویر',
  'Ritonavir-boosted lopinavir': 'رٹوناویر کے ساتھ لوپیناویر',
  'Ritonavir-boosted darunavir': 'رٹوناویر کے ساتھ ڈارونا ویر',
  'Ritonavir': 'رٹوناویر',
  'Raltegravir': 'رالٹیگراویر',
  'Most effective': 'سب سے زیادہ مؤثر',
  'Implants': 'امپلانٹ',
  'Female sterilization': 'خواتین کی نس بندی',
  'Vasectomy': 'مردوں کی نس بندی',
  'Very effective': 'بہت مؤثر',
  'Injectables': 'ٹیکے',
  'Patch & vaginal ring': 'پیچ اور اندام نہانی کا چھلا',
  'Pills': 'گولیاں',
  'Moderately effective': 'درمیانے درجے کا مؤثر',
  'Male condoms': 'مردوں کے کنڈوم',
  'Diaphragm': 'ڈایافرام',
  'Female condoms': 'خواتین کے کنڈوم',
  'Fertility awareness methods': 'زرخیزی سے آگاہی کے طریقے',
  'Least effective': 'سب سے کم مؤثر',
  'Withdrawal': 'انزال سے پہلے علیحدگی',
  'Spermicides': 'مادۂ منویہ کش ادویات',
  'Menarche to < 18 years': 'پہلی ماہواری سے 18 سال سے کم',
  '18–24 years': '18–24 سال',
  '25–29 years': '25–29 سال',
  '30–34 years': '30–34 سال',
  '35–39 years': '35–39 سال',
  '40–45 years': '40–45 سال',
  '≥ 46 years': '≥ 46 سال',
  'Highly effective': 'بہت زیادہ مؤثر',
  'Levonorgestrel IUD': 'لیوونورجسٹریل آئی یو ڈی',
  'Male sterilization (vasectomy)': 'مردوں کی نس بندی (ویزیکٹومی)',
  'STI prevention': 'STI سے بچاؤ',
  'Barrier methods (male condoms)': 'رکاوٹی طریقے (مردوں کے کنڈوم)',
  'No hormones': 'ہارمونز کے بغیر',
  'Barrier methods': 'رکاوٹی طریقے',
  'Lactational amenorrhoea method': 'دودھ پلانے سے ماہواری رکنے کا طریقہ',
  'Regular bleeding': 'باقاعدہ ماہواری',
  'Privacy': 'رازداری',
  'Progestogen-only injectables': 'صرف پروجیسٹوجن کے ٹیکے',
  'Client controlled': 'خود کے اختیار میں',
  'Progestogen-only pills': 'صرف پروجیسٹوجن کی گولیاں',
  'Long lasting': 'طویل مدتی',
  'Implants (up to 3 years)': 'امپلانٹ (3 سال تک)',
  'Levonorgestrel IUD (3–8 years)': 'لیوونورجسٹریل آئی یو ڈی (3–8 سال)',
  'Copper intrauterine device (up to 10 years)': 'کاپر کا رحمی آلہ (10 سال تک)',
  'Female sterilization (permanent)': 'خواتین کی نس بندی (مستقل)',
  'Male sterilization (permanent)': 'مردوں کی نس بندی (مستقل)',
  'Select at least one condition first': 'پہلے کم از کم ایک کیفیت منتخب کریں',
  'Eligibility results saved to your diary':
      'اہلیت کے نتائج آپ کی ڈائری میں محفوظ ہو گئے',
  'Could not save — please try again':
      'محفوظ نہیں ہو سکا — براہِ کرم دوبارہ کوشش کریں',
  'Safe to use': 'استعمال کے لیے محفوظ',
  'Generally safe': 'عموماً محفوظ',
  'Use with caution': 'احتیاط سے استعمال کریں',
  'Not recommended': 'تجویز نہیں کیا جاتا',
  'Not yet assessed': 'ابھی جانچا نہیں گیا',
  'Check with your clinician': 'اپنے معالج سے پوچھیں',
  'Combined hormonal contraceptives': 'مشترکہ ہارمونل مانع حمل',
  '91–99% effective': '91–99٪ مؤثر',
  'No STI protection': 'STI سے تحفظ نہیں',
  'Routine required': 'باقاعدگی ضروری',
  'Estrogen-free': 'ایسٹروجن کے بغیر',
  'Daily routine': 'روزانہ کا معمول',
  '94–99% effective': '94–99٪ مؤثر',
  'Every 2–3 months': 'ہر 2–3 ماہ بعد',
  'Delayed fertility return': 'زرخیزی دیر سے لوٹتی ہے',
  '>99% effective': '99٪ سے زیادہ مؤثر',
  'Set and forget': 'لگائیں اور بھول جائیں',
  '3 years': '3 سال',
  'Long-term': 'طویل مدتی',
  'Hormone-free': 'ہارمون سے پاک',
  'Up to 10 years': '10 سال تک',
  '82–98% effective': '82–98٪ مؤثر',
  'STI protection (condoms)': 'STI سے تحفظ (کنڈوم)',
  'User-dependent': 'استعمال کرنے والی پر منحصر',
  '98% effective (first 6 months)': '98٪ مؤثر (پہلے 6 ماہ)',
  'No cost': 'مفت',
  'Time-limited': 'محدود مدت',
  'Conditions apply': 'شرائط لاگو',
  'Permanent': 'مستقل',
  'One-time procedure': 'ایک بار کا عمل',
  'Simple procedure': 'آسان طریقۂ کار',
  'Delayed effectiveness': 'اثر دیر سے شروع ہوتا ہے',
  'Condom': 'کنڈوم',
  '85–98% effective': '85–98٪ مؤثر',
  'STI protection': 'STI سے تحفظ',
  'Combined Pill (OCP)': 'مشترکہ گولی (OCP)',
  'IUCD': 'آئی یو سی ڈی (رحمی آلہ)',
  'Implant': 'امپلانٹ',
  'Emergency Contraception': 'ہنگامی مانع حمل',
  '75–99% effective': '75–99٪ مؤثر',
  'After the fact': 'ہم بستری کے بعد',
  'Time-sensitive': 'وقت کی پابند',
  'Not a regular method': 'باقاعدہ طریقہ نہیں',
  'Contraception': 'مانع حمل',
  'My Plan': 'میرا منصوبہ',
  'CONTRACEPTION METHODS': 'مانع حمل کے طریقے',
  'Eligibility tool': 'اہلیت جانچنے کا ٹول',
  'Methods': 'طریقے',
  'How to use the tool': 'ٹول کیسے استعمال کریں',
  'Medical eligibility criteria\nfor contraceptive use':
      'مانع حمل کے استعمال کے لیے\nطبی اہلیت کے معیار',
  'Based on established medical guidance, adapted to help you understand what\'s safe for you.':
      'مستند طبی رہنمائی کی بنیاد پر، تاکہ آپ سمجھ سکیں کہ آپ کے لیے کیا محفوظ ہے۔',
  'Check conditions against medical guidance':
      'اپنی کیفیات کو طبی رہنمائی سے ملا کر دیکھیں',
  'Browse all contraception methods': 'مانع حمل کے تمام طریقے دیکھیں',
  'Additional info': 'مزید معلومات',
  'Understand what your results mean': 'سمجھیں کہ آپ کے نتائج کا کیا مطلب ہے',
  'A quick guide to the eligibility checker':
      'اہلیت جانچنے والے ٹول کی مختصر رہنمائی',
  'Back': 'واپس',
  'CONDITIONS THAT APPLY TO YOU': 'آپ پر لاگو ہونے والی کیفیات',
  'WHAT MATTERS TO YOU': 'آپ کے لیے کیا اہم ہے',
  'Check my eligibility': 'میری اہلیت جانچیں',
  'YOUR RESULTS': 'آپ کے نتائج',
  'Saved to My Diary': 'میری ڈائری میں محفوظ',
  'Save these results to my diary': 'یہ نتائج میری ڈائری میں محفوظ کریں',
  'Conditions': 'کیفیات',
  'Preferences': 'ترجیحات',
  'METHODS THAT FIT': 'موزوں طریقے',
  'No conditions available right now. Please try again later.':
      'ابھی کوئی کیفیت دستیاب نہیں۔ براہِ کرم بعد میں کوشش کریں۔',
  'I\'m using this method': 'میں یہ طریقہ استعمال کر رہی ہوں',
  'Emergency contraception': 'ہنگامی مانع حمل',
  'Effectiveness of methods': 'طریقوں کی تاثیر',
  'Antiretroviral medications and abbreviations':
      'اینٹی ریٹرو وائرل ادویات اور مخففات',
  'NA = not applicable': 'NA = لاگو نہیں',
  'Use in any circumstance': 'ہر حالت میں استعمال کریں',
  'Generally use the method': 'عموماً یہ طریقہ استعمال کریں',
  'Not usually recommended unless no better option':
      'عموماً تجویز نہیں، جب تک کوئی بہتر اختیار نہ ہو',
  'Method should not be used': 'یہ طریقہ استعمال نہ کریں',
  'Understanding your results': 'اپنے نتائج کو سمجھیں',
  'Comparing effectiveness': 'تاثیر کا موازنہ',
  'Chance of pregnancy in the first year of typical use — lower is more effective.':
      'عام استعمال کے پہلے سال میں حمل ٹھہرنے کا امکان — جتنا کم، اتنا زیادہ مؤثر۔',
  'Select your conditions': 'اپنی کیفیات منتخب کریں',
  'Tap "Check my eligibility"': '"میری اہلیت جانچیں" پر ٹیپ کریں',
  'The app matches your selections against established guidance for each method.':
      'ایپ آپ کے انتخاب کو ہر طریقے کے لیے مستند رہنمائی سے ملاتی ہے۔',
  'Read the category numbers': 'زمرے کے نمبر پڑھیں',
  'Check "Additional info"': '"مزید معلومات" دیکھیں',
  'Review what each category means, plus how methods compare on effectiveness.':
      'دیکھیں کہ ہر زمرے کا کیا مطلب ہے، اور طریقوں کی تاثیر میں کیا فرق ہے۔',
  'When in doubt, ask a provider': 'شک ہو تو معالج سے پوچھیں',
  'This tool is educational — a healthcare provider can give guidance specific to you.':
      'یہ ٹول تعلیمی ہے — آپ کے لیے مخصوص رہنمائی ایک معالج ہی دے سکتا ہے۔',
  'Protective Sex': 'محفوظ جنسی تعلق',
  'WHAT IS PCOS?': 'PCOS کیا ہے؟',
  'PCOS basics': 'PCOS کی بنیادی باتیں',
  'SYMPTOMS & DIAGNOSIS': 'علامات اور تشخیص',
  'How PCOS presents': 'PCOS کیسے ظاہر ہوتا ہے',
  'Menstrual irregularities': 'ماہواری کی بے قاعدگیاں',
  'Hyperandrogenism': 'مردانہ ہارمونز کی زیادتی',
  'Metabolic symptoms': 'میٹابولک علامات',
  'Mood changes': 'موڈ میں تبدیلیاں',
  'Irregular periods': 'بے قاعدہ ماہواری',
  'Hirsutism': 'غیر معمولی بالوں کی افزائش',
  'Insulin resistance': 'انسولین کے خلاف مزاحمت',
  'Diagnosis (Rotterdam Criteria)': 'تشخیص (روٹرڈیم معیار)',
  'How it is identified': 'اس کی شناخت کیسے ہوتی ہے',
  'Irregular or absent ovulation': 'بے قاعدہ یا غیر موجود بیضہ ریزی',
  'Blood tests': 'خون کے ٹیسٹ',
  '2 of 3 criteria': '3 میں سے 2 معیار',
  'HORMONES & CAUSES': 'ہارمونز اور وجوہات',
  'Hormonal Imbalances': 'ہارمونل عدم توازن',
  'What goes wrong inside the body': 'جسم کے اندر کیا گڑبڑ ہوتی ہے',
  'High LH': 'LH کی زیادتی',
  'High androgens': 'اینڈروجنز کی زیادتی',
  'Low SHBG': 'SHBG کی کمی',
  'MANAGEMENT & TREATMENT': 'انتظام اور علاج',
  'Lifestyle & Diet': 'طرزِ زندگی اور غذا',
  'First-line management': 'پہلا قدم: بنیادی انتظام',
  'Diet': 'غذا',
  'Exercise': 'ورزش',
  'Sleep & stress': 'نیند اور ذہنی دباؤ',
  'Low-GI diet': 'کم گلائسیمک انڈیکس والی غذا',
  'Sleep hygiene': 'نیند کی اچھی عادات',
  'Medications': 'ادویات',
  'Medical treatment options': 'طبی علاج کے اختیارات',
  'Combined pill': 'مشترکہ گولی',
  'Metformin': 'میٹفارمن',
  'Anti-androgens': 'اینٹی اینڈروجنز',
  'Fertility medication': 'زرخیزی کی ادویات',
  'Long-Term Health Risks': 'طویل مدتی صحت کے خطرات',
  'Why monitoring over time matters': 'وقت کے ساتھ نگرانی کیوں ضروری ہے',
  'Type 2 diabetes': 'ٹائپ 2 ذیابیطس',
  'Endometrial health': 'بچہ دانی کی اندرونی تہہ کی صحت',
  'Some fields were pre-filled from your profile. Review and edit as needed.':
      'کچھ خانے آپ کے پروفائل سے پہلے سے بھرے گئے ہیں۔ دیکھ لیں اور ضرورت ہو تو درست کریں۔',
  'PERSONAL DETAILS': 'ذاتی تفصیلات',
  'Age (yrs)': 'عمر (سال)',
  'Weight (kg)': 'وزن (کلوگرام)',
  'Height (cm)': 'قد (سینٹی میٹر)',
  'Cycle length (days)': 'سائیکل کی لمبائی (دن)',
  'HORMONAL & LAB MARKERS': 'ہارمونل اور لیب کے اشاریے',
  'BLOOD PRESSURE': 'بلڈ پریشر',
  'Systolic (mmHg)': 'سسٹولک (mmHg)',
  'Diastolic (mmHg)': 'ڈائسٹولک (mmHg)',
  'ULTRASOUND FINDINGS': 'الٹراساؤنڈ کے نتائج',
  'Follicle No. (L)': 'فولیکل کی تعداد (بایاں)',
  'Follicle No. (R)': 'فولیکل کی تعداد (دایاں)',
  'Avg. F size (L) (mm)': 'فولیکل کا اوسط سائز (بایاں) (mm)',
  'Avg. F size (R) (mm)': 'فولیکل کا اوسط سائز (دایاں) (mm)',
  'Endometrium (mm)': 'بچہ دانی کی اندرونی تہہ (mm)',
  'SYMPTOMS & LIFESTYLE': 'علامات اور طرزِ زندگی',
  'Weight Gain': 'وزن میں اضافہ',
  'Hair Growth': 'بالوں کی غیر معمولی افزائش',
  'Skin Darkening': 'جلد کا سیاہ ہونا',
  'Hair Loss': 'بالوں کا گرنا',
  'Pimples': 'دانے',
  'Fast Food': 'فاسٹ فوڈ',
  'Required': 'ضروری ہے',
  'Enter a number': 'نمبر درج کریں',
  'CYCLE REGULARITY': 'سائیکل کی باقاعدگی',
  'Regular': 'باقاعدہ',
  'Irregular': 'بے قاعدہ',
  'Run PCOS Detection': 'PCOS کی جانچ کریں',
  'PCOS Guide': 'PCOS گائیڈ',

  // -- PCOS screening result (dynamic bases) --
  'PCOS Detected': 'PCOS کی نشاندہی ہوئی',
  'No PCOS Detected': 'PCOS کی نشاندہی نہیں ہوئی',
  'Unknown': 'نامعلوم',
  'Unknown model': 'نامعلوم ماڈل',
  'Model': 'ماڈل',
  'Endo check': 'اینڈو چیک',
  'Not now': 'ابھی نہیں',

  // -- Doctor-visit script fragments --
  'years old': 'سال کی',
  'here for a check-up': 'چیک اپ کے لیے آئی ہوں',
  'and': 'اور',
  'Married': 'شادی شدہ',
  'Unmarried': 'غیر شادی شدہ',
  'I am': 'میں',
  'kg': 'کلوگرام',
  'cm tall': 'سینٹی میٹر قد',
  'My periods are': 'میری ماہواری',
  ', usually about': '، عام طور پر تقریباً',
  'days apart': 'دن کے وقفے سے',
  "Things I've noticed:": 'میں نے یہ چیزیں محسوس کیں:',
  'I tried a PCOS screening in an app, which showed:':
      'میں نے ایک ایپ میں PCOS کی جانچ کی، جس میں یہ سامنے آیا:',
  'I understand it is not a diagnosis, and I would like your professional opinion.':
      'میں سمجھتی ہوں کہ یہ تشخیص نہیں، اور میں آپ کی پیشہ ورانہ رائے چاہتی ہوں۔',
  'My preferences:': 'میری ترجیحات:',
  'estimated likelihood': 'تخمینی امکان',
  'Score': 'اسکور',

  // -- Lab labels (units stay in Latin) --
  'PRL (ng/mL)': 'پرولیکٹن (ng/mL)',
  'PRG (ng/mL)': 'پروجیسٹرون (ng/mL)',
  'RBS (mg/dl)': 'فاسٹنگ شوگر (mg/dl)',
  'Vit D3 (ng/mL)': 'وٹامن ڈی3 (ng/mL)',
};

const Map<String, String> _months = {
  'Jan': 'جنوری',
  'January': 'جنوری',
  'Feb': 'فروری',
  'February': 'فروری',
  'Mar': 'مارچ',
  'March': 'مارچ',
  'Apr': 'اپریل',
  'April': 'اپریل',
  'May': 'مئی',
  'Jun': 'جون',
  'June': 'جون',
  'Jul': 'جولائی',
  'July': 'جولائی',
  'Aug': 'اگست',
  'August': 'اگست',
  'Sep': 'ستمبر',
  'September': 'ستمبر',
  'Oct': 'اکتوبر',
  'October': 'اکتوبر',
  'Nov': 'نومبر',
  'November': 'نومبر',
  'Dec': 'دسمبر',
  'December': 'دسمبر',
};

const Map<String, String> _weekdays = {
  'Mon': 'پیر',
  'Tue': 'منگل',
  'Wed': 'بدھ',
  'Thu': 'جمعرات',
  'Fri': 'جمعہ',
  'Sat': 'ہفتہ',
  'Sun': 'اتوار',
  'MO': 'پیر',
  'TU': 'منگل',
  'WE': 'بدھ',
  'TH': 'جمعرات',
  'FR': 'جمعہ',
  'SA': 'ہفتہ',
  'SU': 'اتوار',
};

const Map<String, String> _phases = {
  'Menstrual': 'ماہواری',
  'Follicular': 'فولیکولر',
  'Ovulation': 'بیضہ ریزی',
  'Luteal': 'لیوٹیل',
};

const Map<String, String> _units = {
  'kg': 'کلوگرام',
  'cm': 'سینٹی میٹر',
  'hrs': 'گھنٹے',
  'days': 'دن',
};

String _phase(String p) => _phases[p] ?? translate(p);

final List<(RegExp, String Function(Match))> _patterns = [
  // Dates: "Mon, October 5", "Oct 5, 2026", "October 5, 2026 · 3:05 PM"
  (
    RegExp(
      r'^(?:([A-Z][a-z]{2}), )?([A-Z][a-z]{2,8}) (\d{1,2})(?:, (\d{4}))?(?: · (.+))?$',
    ),
    (m) {
      final month = _months[m[2]];
      if (month == null) return m[0]!;
      final wd = m[1] == null ? '' : '${_weekdays[m[1]] ?? m[1]}، ';
      final yr = m[4] == null ? '' : ' ${m[4]}';
      final time = m[5] == null
          ? ''
          : ' · ${m[5]!.replaceAll('AM', 'صبح').replaceAll('PM', 'شام')}';
      return '$wd${m[3]} $month$yr$time';
    },
  ),
  (
    RegExp(r'^([A-Z][a-z]{2,8}) (\d{4})$'),
    (m) => _months[m[1]] == null ? m[0]! : '${_months[m[1]]} ${m[2]}',
  ),
  (RegExp(r'^Ovulation in (\d+)d$'), (m) => 'بیضہ ریزی ${m[1]} دن میں'),
  (RegExp(r'^In (\d+)d$'), (m) => '${m[1]} دن میں'),
  (RegExp(r'^(\d+)d$'), (m) => '${m[1]} دن'),
  (RegExp(r'^(\d+) selected$'), (m) => '${m[1]} منتخب'),
  (RegExp(r'^(\d+) methods$'), (m) => '${m[1]} طریقے'),
  (RegExp(r'^Day (\d+) • (.+)$'), (m) => 'دن ${m[1]} • ${_phase(m[2]!)}'),
  (
    RegExp(r'^(Menstrual|Follicular|Ovulation|Luteal) Phase$'),
    (m) => '${_phase(m[1]!)} مرحلہ',
  ),
  (RegExp(r'^Days (\d+)–(\d+)$'), (m) => 'دن ${m[1]}–${m[2]}'),
  (RegExp(r'^Day (\d+) \(avg\)$'), (m) => 'دن ${m[1]} (اوسط)'),
  (RegExp(r'^Day (\d+)$'), (m) => 'دن ${m[1]}'),
  (
    RegExp(r'^(\d+(?:\.\d+)?) (kg|cm|hrs|days)$'),
    (m) => '${m[1]} ${_units[m[2]]}',
  ),
  (RegExp(r'^Flow logged: (.+)$'), (m) => 'بہاؤ درج ہوا: ${translate(m[1]!)}'),
  (RegExp(r'^Mood logged: (.+)$'), (m) => 'موڈ درج ہوا: ${translate(m[1]!)}'),
  (RegExp(r'^Last updated: (.+)$'), (m) => 'آخری اپ ڈیٹ: ${translate(m[1]!)}'),
  (
    RegExp(r'^(.+) saved to your diary$'),
    (m) => '${translate(m[1]!)} آپ کی ڈائری میں محفوظ ہو گیا',
  ),
  (
    RegExp(r'^(Good morning|Good afternoon|Good evening), (.+)$'),
    (m) => '${_ur[m[1]]}، ${m[2]}',
  ),
  (
    RegExp(r'^Worth a look: (.+)$'),
    (m) => 'دیکھنے کے قابل: ${translate(m[1]!)}',
  ),
  (
    RegExp(r'^Open the (.+) tab to check this out$'),
    (m) => 'یہ دیکھنے کے لیے "${translate(m[1]!)}" ٹیب کھولیں',
  ),
  (
    RegExp(r'^Eligibility Check — (\d+) condition\(s\)$'),
    (m) => 'اہلیت کی جانچ — ${m[1]} کیفیات',
  ),
  (RegExp(r'^PCOS Check — (.+)$'), (m) => 'PCOS چیک — ${translate(m[1]!)}'),
  (
    RegExp(r'^Protection Method — (.+)$'),
    (m) => 'مانع حمل کا طریقہ — ${translate(m[1]!)}',
  ),
  (RegExp(r'^Mood — (.+)$'), (m) => 'موڈ — ${translate(m[1]!)}'),
  (
    RegExp(r'^(\d+) of (\d+) methods rated "safe to use"$'),
    (m) => '${m[2]} میں سے ${m[1]} طریقے "استعمال کے لیے محفوظ" قرار پائے',
  ),
  (
    RegExp(r'^(\d+) stories written today$'),
    (m) => 'آج ${m[1]} واقعے لکھے گئے',
  ),

  // -- PCOS screening result --
  (
    RegExp(r'^Estimated PCOS likelihood: ([\d.]+)%$'),
    (m) => 'PCOS کا تخمینی امکان: ${m[1]}%',
  ),
  (
    RegExp(r'^Model: (.+?)(?: · development accuracy ([\d.]+)%)?$'),
    (m) => m[2] == null
        ? 'ماڈل: ${m[1]}'
        : 'ماڈل: ${m[1]} · ترقیاتی درستگی ${m[2]}%',
  ),
  (
    RegExp(
      r'^(PCOS Detected|No PCOS Detected) \(estimated likelihood (\d+)%\)$',
    ),
    (m) => '${translate(m[1]!)} (تخمینی امکان ${m[2]}%)',
  ),

  // -- Form validation --
  (
    RegExp(r'^Must be between ([\d.]+) and ([\d.]+)$'),
    (m) => '${m[1]} اور ${m[2]} کے درمیان ہونا چاہیے',
  ),

  // -- Timers and scores --
  (
    RegExp(r'^Resend code \((\d+) s\)$'),
    (m) => 'کوڈ دوبارہ بھیجیں (${m[1]} سیکنڈ)',
  ),
  (
    RegExp(r'^Endo check \((.+?)\) — score (\d+)/(\d+): (.+)$', dotAll: true),
    (m) =>
        'اینڈو چیک (${translate(m[1]!)}) — اسکور ${m[2]}/${m[3]}: '
        '${translate(m[4]!)}',
  ),
  (RegExp(r'^Score (\d+)/(\d+)$'), (m) => 'اسکور ${m[1]}/${m[2]}'),

  // -- Misc dynamic UI --
  (
    RegExp(r"^Full guidance for (.+) hasn't been added yet\.$"),
    (m) => '${translate(m[1]!)} کے لیے مکمل رہنمائی ابھی شامل نہیں کی گئی۔',
  ),
  (
    RegExp(
      r'^The server could not delete your account right now \(HTTP (\d+)\)\. '
      r'Nothing was deleted -- please try again later\.$',
    ),
    (m) =>
        'سرور ابھی آپ کا اکاؤنٹ حذف نہیں کر سکا (HTTP ${m[1]})۔ '
        'کچھ بھی حذف نہیں ہوا — براہ کرم بعد میں دوبارہ کوشش کریں۔',
  ),
  (
    RegExp(r"^Last time you mentioned feeling (.+) -- how's that now\?$"),
    (m) =>
        'پچھلی بار آپ نے ${translate(m[1]![0].toUpperCase() + m[1]!.substring(1))} محسوس کرنے کا ذکر کیا تھا — '
        'اب کیسا محسوس ہو رہا ہے؟',
  ),
];

/// Returns the Urdu version of [s], or [s] unchanged if there is none yet.
String translate(String s) {
  final hit = urStrings[s] ?? _ur[s] ?? urExtra[s];
  if (hit != null) return hit;

  final t = s.trim();
  if (t.isEmpty) return s;
  if (t != s) {
    final h2 = urStrings[t] ?? _ur[t] ?? urExtra[t];
    if (h2 != null) {
      final start = s.indexOf(t);
      return '${s.substring(0, start)}$h2${s.substring(start + t.length)}';
    }
  }

  // The AI provider is a brand name and stays in Latin script. Older copy
  // was translated with the generic phrase "an external AI service"; when a
  // sentence now names the real provider, reuse that translation and swap
  // the Urdu generic phrase for the brand name.
  if (s.contains(kAiProviderName)) {
    final generic = s.replaceAll(kAiProviderName, 'an external AI service');
    final h3 = _ur[generic] ?? urExtra[generic];
    if (h3 != null) {
      return h3.replaceAll('ایک بیرونی AI سروس', kAiProviderName);
    }
  }

  // Text with numbers in it ("3 days late", "Score 7/19"): look the
  // sentence up with each number swapped for a placeholder ({n}, {n2},
  // {n3}...) so one dictionary entry covers every value.
  final numbered = _byNumberTemplate(t);
  if (numbered != null) return numbered;

  for (final (re, build) in _patterns) {
    final m = re.firstMatch(t);
    if (m == null) continue;
    final out = build(m);
    // A pattern that matched but could not translate (e.g. the date
    // pattern seeing "Day 3") falls through to the next one.
    if (out != m[0]) return out;
  }

  // Joined pieces ("Journal Entry — Happy", "Cramps, Bloating · note",
  // "Smoking · 1 of 3 methods..."): translate each piece on its own and
  // keep the pieces that are user data (names, notes) as they are.
  for (final sep in const [' · ', ' — ', ' • ', ': ', ', ']) {
    if (!t.contains(sep)) continue;
    final parts = t.split(sep);
    var changed = false;
    final out = parts.map((p) {
      final tp = translate(p);
      if (tp != p) changed = true;
      return tp;
    }).toList();
    if (changed) return out.join(sep == ', ' ? '، ' : sep);
  }
  return s;
}

final RegExp _number = RegExp(r'\d+(?:[.,]\d+)?');

String? _byNumberTemplate(String t) {
  final nums = _number.allMatches(t).map((m) => m[0]!).toList();
  if (nums.isEmpty || nums.length > 5) return null;
  var i = 0;
  final key = t.replaceAllMapped(_number, (_) {
    i++;
    return i == 1 ? '{n}' : '{n$i}';
  });
  final hit = urStrings[key] ?? _ur[key] ?? urExtra[key];
  if (hit == null) return null;
  var out = hit;
  for (var j = 0; j < nums.length; j++) {
    out = out.replaceAll(j == 0 ? '{n}' : '{n${j + 1}}', nums[j]);
  }
  return out;
}
