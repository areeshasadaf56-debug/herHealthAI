// Urdu translations, keyed by the exact English text the app shows.
//
// HOW TO ADD TEXT
// 1. Write the English in the widget as usual: Text('Save entry').
//    For text built from variables use a placeholder template instead of
//    string interpolation: tr('{n} days late', {'n': days}).
// 2. Add the same English (or template) here with its Urdu.
// 3. Run `flutter test test/urdu_coverage_test.dart`: it opens every
//    screen in Urdu and fails, listing the text, if any English is left.
//
// Entries here win over the older maps (urdu_string.dart, ur_extra.dart),
// so a better wording can be added here without touching those files.
// Each feature has its own section; add new sections at the end to keep
// merges between branches simple.

const Map<String, String> urStrings = {
  // ---- Corrections to older wording ----
  'Saheli is thinking…': 'سہیلی سوچ رہی ہے…',
  'How have I been feeling this week?': 'اس ہفتے میں کیسا محسوس کرتی رہی ہوں؟',
  'Nothing written yet today': 'آج ابھی کچھ نہیں لکھا',
  '1 story written today': 'آج ایک اندراج لکھا گیا',
  '{n} stories written today': 'آج {n} اندراج لکھے گئے',
  'Your check-in companion': 'آپ کی ہمدم سہیلی',
  'there ♡': 'پیاری ♡',
  "Hi -- I'm here to check in on how you've really been. Take your time, there's no rush. How have you been feeling lately, overall?":
      'السلام علیکم! میں یہ جاننا چاہتی ہوں کہ آپ واقعی کیسی ہیں۔ آرام سے بتائیں، کوئی جلدی نہیں۔ آج کل مجموعی طور پر آپ کیسا محسوس کر رہی ہیں؟',

  // ---- Language switch and Profile ----
  'LANGUAGE': 'زبان',
  'App language': 'ایپ کی زبان',
  'Saheli replies in this language too.': 'سہیلی بھی اسی زبان میں جواب دے گی۔',
  'CYCLE': 'سائیکل',

  // ---- Sign in, sign up, password, email verification ----
  'Show password': 'پاس ورڈ دکھائیں',
  'Hide password': 'پاس ورڈ چھپائیں',
  'Verify Email': 'ای میل کی تصدیق',
  'Verify': 'تصدیق کریں',
  'Enter the code we sent to {email} and choose a new password.':
      '{email} پر بھیجا گیا کوڈ درج کریں اور نیا پاس ورڈ منتخب کریں۔',
  'DEV MODE: this server has no email configured, so your code is {n} (normally this arrives in your email inbox).':
      'ڈیولپر موڈ: اس سرور پر ای میل سیٹ نہیں، اس لیے آپ کا کوڈ {n} ہے (عام طور پر یہ آپ کے ای میل ان باکس میں آتا ہے)۔',

  // ---- Saheli chat ----
  'Undo': 'واپس لیں',
  'Retry': 'دوبارہ کوشش کریں',
  'Take me to {place}?': '{place} پر چلیں؟',
  'Message Saheli…': 'سہیلی کو پیغام لکھیں…',
  '{file} is too large (max 8 MB).': '{file} بہت بڑی ہے (زیادہ سے زیادہ 8 MB)۔',
  "Couldn't open the link. Visit {url} in your browser.":
      'لنک نہیں کھل سکا۔ اپنے براؤزر میں {url} کھولیں۔',
  "Saheli couldn't reply just now. Please try again in a moment.":
      'سہیلی ابھی جواب نہیں دے سکی۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔',
  'The assistant is unavailable right now (HTTP {n}). Please try again shortly.':
      'سہیلی اس وقت دستیاب نہیں (HTTP {n})۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔',
  'PCOS Screening': 'PCOS اسکریننگ',
  'You can run a quick PCOS screening and see your result.':
      'آپ PCOS کی فوری اسکریننگ کر کے اپنا نتیجہ دیکھ سکتی ہیں۔',
  'Learn about endometriosis signs and check your symptoms.':
      'اینڈومیٹریوسس کی علامات کے بارے میں جانیں اور اپنی علامات چیک کریں۔',
  'Log your mood and symptoms so you can spot patterns over time.':
      'اپنا موڈ اور علامات لکھتی رہیں تاکہ وقت کے ساتھ پیٹرن سامنے آئیں۔',
  'Contraception & Protection': 'مانعِ حمل اور تحفظ',
  'Explore contraception options and check which suit you.':
      'مانعِ حمل کے طریقے دیکھیں اور جانیں کہ کون سا آپ کے لیے موزوں ہے۔',
  'See your fertile window and ovulation estimate.':
      'اپنے زرخیز دن اور بیضہ ریزی کا اندازہ دیکھیں۔',
  'Cycle Tracker': 'سائیکل ٹریکر',
  'Open your calendar to log or review your cycle.':
      'اپنا سائیکل درج کرنے یا دیکھنے کے لیے کیلنڈر کھولیں۔',
  'Read simple guides about your body and cycle.':
      'اپنے جسم اور سائیکل کے بارے میں آسان رہنما پڑھیں۔',

  // ---- Home ----
  'Late': 'تاخیر',
  '{n} days late': '{n} دن کی تاخیر',
  'You most often felt {mood} ({n} of {total} logged days).':
      'آپ زیادہ تر {mood} رہیں (درج کیے گئے {total} دنوں میں سے {n} دن)۔',
  'Most reported: {list}.': 'سب سے زیادہ بتائی گئی علامات: {list}۔',
  '{name} ({n}x)': '{name} ({n} بار)',

  // ---- Diary ----
  'Delete': 'حذف کریں',
  'Likelihood: {n}%': 'امکان: {n}%',
  '"{title}" will be permanently removed from your diary. This can\'t be undone.':
      '"{title}" آپ کی ڈائری سے ہمیشہ کے لیے حذف ہو جائے گا۔ یہ عمل واپس نہیں ہو سکتا۔',
  "Couldn't save your diary entry. Please try again.":
      'آپ کا ڈائری اندراج محفوظ نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔',
  'Never': 'کبھی نہیں',
  '1-2x/week': 'ہفتے میں 1-2 بار',
  '3+/week': 'ہفتے میں 3+ بار',
  'Poor': 'کمزور',
  'Average': 'درمیانی',
  'Good': 'اچھی',
  'Single': 'غیر شادی شدہ',
  'Other': 'دیگر',
  'Journal Entry': 'ڈائری اندراج',

  // ---- Profile editor headings ----
  '👤  Demographics': '👤  بنیادی معلومات',
  '🌿  Lifestyle': '🌿  طرزِ زندگی',
  '🩷  Reproductive Health': '🩷  تولیدی صحت',
  '💛  Wellbeing (self-reported)': '💛  ذہنی و جسمانی کیفیت (اپنی رائے)',
  '🩺  Doctor Visit Notes': '🩺  ڈاکٹر سے ملاقات کے نوٹس',
  'Must be between {n} and {n2}': '{n} اور {n2} کے درمیان ہونا چاہیے',

  // ---- Calendar and cycle ----
  '{date} will no longer be marked as a period day.':
      '{date} اب ماہواری کا دن شمار نہیں ہوگا۔',
  'Mark {date} as the first day of your period? Your predictions will update.':
      'کیا {date} کو ماہواری کا پہلا دن درج کریں؟ آپ کے اندازے اسی کے مطابق بدل جائیں گے۔',
  'Cycle day {day} of {length}, {phase} phase':
      'سائیکل کا دن {day} از {length}، {phase} مرحلہ',
  'Cycle overview: period days {n} to {n2}, fertile window days {n3} to {n4}, ovulation day {n5}, today is day {n6}':
      'سائیکل کا جائزہ: ماہواری دن {n} سے {n2}، زرخیز دن {n3} سے {n4}، بیضہ ریزی دن {n5}، آج دن {n6}',
  'Privacy summary last updated {date}':
      'رازداری کا خلاصہ آخری بار {date} کو تازہ کیا گیا',

  // ---- PCOS tags ----
  '{n}–{n2}% prevalence': '{n}–{n2}% خواتین میں',
  'All body sizes': 'ہر جسامت میں',
  'Often undiagnosed': 'اکثر تشخیص نہیں ہوتی',
  'Many conceive': 'بہت سی حاملہ ہو جاتی ہیں',
  'Early antenatal care': 'حمل کی جلد دیکھ بھال',
  'Mood support': 'موڈ کے لیے سہارا',
  'Sleep apnoea': 'نیند میں سانس رکنا',
  'No perfection': 'کامل ہونا ضروری نہیں',
  'Irregular cycles': 'بے قاعدہ سائیکل',
  'Fertility': 'زرخیزی',
  'Metabolic health': 'میٹابولک صحت',

  // ---- Endometriosis tags ----
  'Adenomyosis': 'ایڈینومائیوسس',
  'Stage I–IV': 'مرحلہ I تا IV',
  'Ovarian cysts': 'بیضہ دانی کے سسٹ',
  'Deep infiltrating': 'گہرا پھیلاؤ',
  'Genetics': 'موروثیت',
  'Immune factors': 'مدافعتی عوامل',
  'Food': 'غذا',
  'Heat & movement': 'گرمائش اور حرکت',
  'Pelvic physio': 'پیڑو کی فزیوتھراپی',
  'Many conceive naturally': 'بہت سی قدرتی طور پر حاملہ ہو جاتی ہیں',
  'Specialist care': 'ماہر ڈاکٹر کی نگہداشت',
  'Not a cure': 'مکمل علاج نہیں',
  'Severe pain': 'شدید درد',
  'Heavy bleeding': 'زیادہ خون آنا',
  'Seek urgent care': 'فوراً طبی مدد لیں',
  'Symptom diary': 'علامات کی ڈائری',
  'Specialist referral': 'ماہر کے پاس ریفرل',
  'Second opinion': 'دوسری رائے',
  'Sometimes': 'کبھی کبھی',

  // ---- Protection tags and abbreviations ----
  'Use every time': 'ہر بار استعمال کریں',
  'Latex-free': 'لیٹیکس سے پاک',
  'Practice needed': 'مشق درکار',
  'Reusable': 'دوبارہ قابلِ استعمال',
  'Needs fitting': 'فٹنگ ضروری',
  'Less effective alone': 'اکیلے کم مؤثر',
  'Daily tracking': 'روزانہ حساب',
  'No devices': 'کوئی آلہ نہیں',
  'Relies on control': 'ضبط پر منحصر',
  'Copper IUD is strongest': 'کاپر IUD سب سے مؤثر',
  'NA': 'لاگو نہیں',

  // ---- Server and network messages ----
  'Could not load conditions right now (HTTP {n}). Please try again shortly.':
      'کیفیات ابھی لوڈ نہیں ہو سکیں (HTTP {n})۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔',
  'Could not load methods right now (HTTP {n}). Please try again shortly.':
      'طریقے ابھی لوڈ نہیں ہو سکے (HTTP {n})۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔',
  'Could not load effectiveness data right now (HTTP {n}). Please try again shortly.':
      'مؤثریت کا ڈیٹا ابھی لوڈ نہیں ہو سکا (HTTP {n})۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔',
  'The server had a problem (HTTP {n}). Please try again shortly.':
      'سرور میں مسئلہ پیش آیا (HTTP {n})۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔',
  'The server couldn’t accept the update right now (HTTP {n}). Your changes are saved on this device.':
      'سرور ابھی تبدیلی قبول نہیں کر سکا (HTTP {n})۔ آپ کی تبدیلیاں اس ڈیوائس پر محفوظ ہیں۔',
  'The server refused to delete your data right now (HTTP {n}). Nothing was deleted -- please try again later.':
      'سرور نے ابھی آپ کا ڈیٹا حذف کرنے سے انکار کیا (HTTP {n})۔ کچھ بھی حذف نہیں ہوا — براہ کرم بعد میں دوبارہ کوشش کریں۔',

  // ---- Brand ----
  'Wellness ': 'ویلنس ',

  // ---- Design pack screens (dashboard, cycle tracker, ovulation,
  // diary month, learn videos, protection, PCOS / endo intro, welcome,
  // sign in) ----
  'Take care of yourself today ♡': 'آج اپنا خیال رکھیں ♡',
  'Your Cycle': 'آپ کا سائیکل',
  'Day {n} • {phase} Phase': 'دن {n} • {phase} مرحلہ',
  'Next Period: {date}': 'اگلی ماہواری: {date}',
  'Health Tools': 'صحت کے ٹولز',
  'Day {n}': 'دن {n}',
  '{phase} Phase': '{phase} مرحلہ',
  '{date} • Next Period': '{date} • اگلی ماہواری',
  'Your fertile window is': 'آپ کے زرخیز دن ہیں',
  'View Calendar': 'کیلنڈر دیکھیں',
  'Period Flow': 'ماہواری کا بہاؤ',
  "Today's flow": 'آج کا بہاؤ',
  'Log your flow on period days to see your graph here.':
      'ماہواری کے دنوں میں بہاؤ درج کریں، آپ کا گراف یہاں نظر آئے گا۔',
  'Heaviest on day {n} • last period lasted {m} days':
      'سب سے زیادہ بہاؤ دن {n} کو • پچھلی ماہواری {m} دن رہی',
  'Heaviest on day {n} • last period lasted 1 day':
      'سب سے زیادہ بہاؤ دن {n} کو • پچھلی ماہواری 1 دن رہی',
  'Tap everything you feel today': 'آج جو کچھ محسوس ہو رہا ہے، سب پر ٹیپ کریں',
  '{n} logged': '{n} درج',
  'Mood Swings': 'مزاج میں اتار چڑھاؤ',
  'Food Cravings': 'کھانے کی شدید خواہش',
  'Insomnia': 'بے خوابی',
  'Dizziness': 'چکر آنا',
  'Constipation': 'قبض',
  'Hot Flashes': 'جسم میں اچانک گرمی',
  'Anxiety': 'گھبراہٹ',
  'Ovulation Day': 'بیضہ ریزی کا دن',
  'High chance of conception during this window.':
      'ان دنوں میں حمل ٹھہرنے کا امکان زیادہ ہے۔',
  'Lower chance of conception outside this window.':
      'ان دنوں کے علاوہ حمل ٹھہرنے کا امکان کم ہے۔',
  'Cycle Insight': 'سائیکل کی جھلک',
  'Predictions are estimates, not contraception.':
      'یہ اندازے ہیں، مانعِ حمل طریقہ نہیں۔',
  'Cycle length': 'سائیکل کی لمبائی',
  'Ovulation day of cycle': 'سائیکل میں بیضہ ریزی کا دن',
  'Days until ovulation': 'بیضہ ریزی میں باقی دن',
  'Period length': 'ماہواری کی مدت',
  '{n} days': '{n} دن',
  'Previous month': 'پچھلا مہینہ',
  'Next month': 'اگلا مہینہ',
  'Add Entry': 'اندراج شامل کریں',
  'Recent Entries': 'حالیہ اندراجات',
  'No entries yet. Tap Add Entry to write your first one.':
      'ابھی کوئی اندراج نہیں۔ پہلا اندراج لکھنے کے لیے "اندراج شامل کریں" پر ٹیپ کریں۔',
  'Articles': 'مضامین',
  'Videos': 'ویڈیوز',
  'Read • {n} min': 'پڑھیں • {n} منٹ',
  'Menstrual Health 101': 'ماہواری کی صحت: بنیادی باتیں',
  'How your cycle works': 'آپ کا سائیکل کیسے کام کرتا ہے',
  'PCOS Basics': 'پی سی او ایس کی بنیادی باتیں',
  'Signs, causes and care': 'علامات، وجوہات اور دیکھ بھال',
  'Endometriosis Guide': 'اینڈومیٹریوسس رہنمائی',
  'What it is and when to see a doctor': 'یہ کیا ہے اور ڈاکٹر کو کب دکھائیں',
  'Easing Period Pain': 'ماہواری کے درد میں آرام',
  'Gentle stretches and warmth': 'ہلکی ورزش اور گرمائش',
  'Breathing for Calm': 'سکون کے لیے سانس کی مشق',
  'A 5-minute reset': 'پانچ منٹ کا وقفہ',
  'Watch on YouTube': 'یوٹیوب پر دیکھیں',
  'Videos open on YouTube and are not made by Wellness Saheli.':
      'ویڈیوز یوٹیوب پر کھلتی ہیں اور ویلنس سہیلی کی بنائی ہوئی نہیں ہیں۔',
  'Contraceptive Options': 'مانعِ حمل طریقے',
  'Learn about safe and effective methods':
      'محفوظ اور مؤثر طریقوں کے بارے میں جانیں',
  'Safe Practices': 'محفوظ عادات',
  'Tips for protection and prevention': 'تحفظ اور بچاؤ کے مشورے',
  'Reproductive Health': 'تولیدی صحت',
  'General guidance and care': 'عمومی رہنمائی اور دیکھ بھال',
  'Condoms are the only method that protects against both pregnancy and sexually transmitted infections (STIs).':
      'کنڈوم واحد طریقہ ہے جو حمل اور جنسی طور پر منتقل ہونے والے انفیکشنز (STIs) دونوں سے بچاتا ہے۔',
  'Use a new condom every time, from start to finish, and check the expiry date.':
      'ہر بار نیا کنڈوم شروع سے آخر تک استعمال کریں، اور میعاد کی تاریخ دیکھ لیں۔',
  'Regular STI testing is a normal part of sexual health, even without symptoms.':
      'علامات نہ ہوں تب بھی STI کا باقاعدہ ٹیسٹ جنسی صحت کا عام حصہ ہے۔',
  'The HPV vaccine helps prevent cervical cancer. Ask your doctor if you are eligible.':
      'HPV ویکسین رحم کے منہ کے کینسر سے بچاؤ میں مدد دیتی ہے۔ ڈاکٹر سے پوچھیں کہ کیا آپ اہل ہیں۔',
  'Emergency contraception works best the sooner it is taken after unprotected sex. A pharmacist or doctor can advise.':
      'ہنگامی مانعِ حمل دوا غیر محفوظ تعلق کے بعد جتنی جلدی لی جائے اتنی زیادہ مؤثر ہوتی ہے۔ فارماسسٹ یا ڈاکٹر مشورہ دے سکتے ہیں۔',
  'Talking openly with your partner about protection is a sign of care, not mistrust.':
      'شریکِ حیات سے تحفظ کے بارے میں کھل کر بات کرنا فکر کی علامت ہے، بے اعتمادی کی نہیں۔',
  'A cycle anywhere from 21 to 35 days is common. Tracking helps you notice what is normal for you.':
      '21 سے 35 دن کا سائیکل عام ہے۔ ریکارڈ رکھنے سے پتا چلتا ہے کہ آپ کے لیے کیا معمول ہے۔',
  'See a doctor for very heavy bleeding, pain that stops daily life, bleeding between periods or after sex, or no period for 3 months.':
      'بہت زیادہ خون آنے، روزمرہ کام روک دینے والے درد، دو ماہواریوں کے درمیان یا تعلق کے بعد خون آنے، یا 3 ماہ تک ماہواری نہ آنے پر ڈاکٹر کو دکھائیں۔',
  'Cervical screening (a Pap or HPV test) is usually advised every 3 to 5 years from your twenties. Ask what applies to you.':
      'بیس کی دہائی سے عموماً ہر 3 سے 5 سال بعد رحم کے منہ کی اسکریننگ (Pap یا HPV ٹیسٹ) کا مشورہ دیا جاتا ہے۔ پوچھیں کہ آپ کے لیے کیا مناسب ہے۔',
  'Iron-rich food, sleep and movement help with tiredness around your period.':
      'آئرن والی غذا، نیند اور چلنا پھرنا ماہواری کے دنوں کی تھکن میں مدد دیتے ہیں۔',
  'Unusual discharge, itching or a strong smell can be an infection and is easy to treat. Do not feel shy to ask.':
      'غیر معمولی رطوبت، خارش یا تیز بو انفیکشن ہو سکتی ہے جس کا علاج آسان ہے۔ پوچھنے میں جھجک محسوس نہ کریں۔',
  'Stress, weight changes and illness can all shift your cycle for a month or two.':
      'ذہنی دباؤ، وزن میں تبدیلی اور بیماری ایک دو مہینے کے لیے سائیکل بدل سکتے ہیں۔',
  'General information, not a diagnosis. Please see a doctor for advice about you.':
      'یہ عمومی معلومات ہیں، تشخیص نہیں۔ اپنے بارے میں مشورے کے لیے ڈاکٹر سے رجوع کریں۔',
  '(Polycystic Ovary Syndrome)': '(پولی سسٹک اووری سنڈروم)',
  'A common hormonal condition that affects ovulation, periods and overall hormonal balance.':
      'ایک عام ہارمونل کیفیت جو بیضہ ریزی، ماہواری اور مجموعی ہارمونل توازن کو متاثر کرتی ہے۔',
  'A condition where tissue similar to the uterine lining grows outside the uterus, causing pain and other symptoms.':
      'ایسی کیفیت جس میں رحم کی اندرونی تہہ جیسا ٹشو رحم سے باہر بڑھنے لگتا ہے، جس سے درد اور دیگر علامات ہوتی ہیں۔',
  'Causes': 'وجوہات',
  'Management': 'علاج اور دیکھ بھال',
  'Lifestyle Tips': 'طرزِ زندگی کے مشورے',
  'When to See a Doctor': 'ڈاکٹر کو کب دکھائیں',
  "Your Personal\nWomen's Health Companion":
      'خواتین کی صحت کی\nآپ کی ذاتی ساتھی',
  'Wellness\nSaheli': 'ویلنس\nسہیلی',
  'Your Health. Our Care.': 'آپ کی صحت، ہماری فکر۔',
  'Stay Protected': 'محفوظ رہیں',
  'Your health and comfort always come first.': 'آپ کی صحت اور آرام ہمیشہ سب سے پہلے۔',
  'Get Started': 'شروع کریں',
  'Welcome Back': 'خوش آمدید',
  'Continue your health journey': 'اپنی صحت کا سفر جاری رکھیں',
  'Log In': 'لاگ اِن کریں',
  'New here? ': 'یہاں نئی ہیں؟ ',
  'Create an account': 'اکاؤنٹ بنائیں',
};
