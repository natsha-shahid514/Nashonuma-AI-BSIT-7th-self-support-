/// Urdu translations, keyed by the English text used in the app.
///
/// `{name}` placeholders must appear in both the English key and the Urdu
/// value (`test/translation_coverage_test.dart` checks this). Translations
/// should be reviewed by a native Urdu speaker with a health background before
/// release. Latin script is kept only for abbreviations health workers already
/// use (MUAC, BMI, SD, PIN), units, and the NHANES dataset name.
const Map<String, String> urduStrings = {
  // ---- Navigation and general ----
  'Home': 'ہوم',
  'Children': 'بچے',
  'Reports': 'رپورٹس',
  'Settings': 'ترتیبات',
  'Cancel': 'منسوخ کریں',
  'Delete': 'حذف کریں',
  'Edit': 'ترمیم',
  'OK': 'ٹھیک ہے',
  'Close': 'بند کریں',
  'Back': 'واپس',
  'Next': 'آگے',
  'Skip': 'چھوڑیں',
  'Get started': 'شروع کریں',
  'Try again': 'دوبارہ کوشش کریں',
  'Change': 'تبدیل کریں',
  'Remove': 'ہٹائیں',
  'Register': 'اندراج کریں',
  'Go back': 'واپس جائیں',
  'Delete digit': 'ہندسہ مٹائیں',
  'Nashonuma-AI logo': 'نشوونما اے آئی کا لوگو',
  'Page {n} of {total}': 'صفحہ {n} از {total}',
  'Age (years)': 'عمر (سال)',
  'Could not save your progress. Please try again.': 'آپ کی پیش رفت محفوظ نہیں ہو سکی۔ براہِ کرم دوبارہ کوشش کریں۔',
  'I understand this app supports screening and does not diagnose. Results need a health professional’s confirmation.':
      'میں سمجھتا/سمجھتی ہوں کہ یہ ایپ صرف اسکریننگ میں مدد دیتی ہے، تشخیص نہیں کرتی۔ نتائج کی تصدیق ماہرِ صحت سے کروانا ضروری ہے۔',

  // ---- Dates and ages ----
  '{n} day': '{n} دن',
  '{n} days': '{n} دن',
  '{n} month': '{n} ماہ',
  '{n} months': '{n} ماہ',
  '{years} y {months} m': '{years} سال {months} ماہ',
  '{s} s': '{s} سیکنڈ',
  '{m} min': '{m} منٹ',
  '{m} min {s}s': '{m} منٹ {s} سیکنڈ',

  // ---- Dashboard ----
  'Good morning': 'صبح بخیر',
  'Good afternoon': 'سہ پہر بخیر',
  'Good evening': 'شام بخیر',
  'Follow-ups due': 'متوقع فالو اپ',
  'Quick actions': 'فوری اقدامات',
  'Register child': 'بچے کا اندراج',
  'New measurement': 'نئی پیمائش',
  'Growth charts': 'نشوونما کے چارٹ',
  'Recently registered': 'حال ہی میں درج ہوئے',
  'See all': 'سب دیکھیں',
  'Getting started': 'آغاز کیسے کریں',
  'Three steps to your first growth screening.': 'پہلی نشوونما اسکریننگ کے تین مراحل۔',
  'Register a child': 'بچے کا اندراج کریں',
  'Anonymised ID, date of birth and sex': 'گمنام شناختی نمبر، تاریخِ پیدائش اور جنس',
  'Record measurements': 'پیمائشیں درج کریں',
  'Height or length, weight and MUAC': 'قد یا لمبائی، وزن اور MUAC',
  'Review the screening': 'اسکریننگ کا جائزہ لیں',
  'WHO z-scores with AI support': 'عالمی ادارہ صحت کے زیڈ اسکور اور مصنوعی ذہانت کی مدد',
  'Register first child': 'پہلے بچے کا اندراج کریں',
  'No children registered yet. New registrations will appear here.':
      'ابھی کوئی بچہ درج نہیں ہوا۔ نئے اندراجات یہاں نظر آئیں گے۔',

  // ---- Children list and profile ----
  'The children list could not be loaded.': 'بچوں کی فہرست لوڈ نہیں ہو سکی۔',
  'No children registered yet': 'ابھی کوئی بچہ درج نہیں ہوا',
  'Registered children appear here with their age and growth status.':
      'درج شدہ بچے اپنی عمر اور نشوونما کی حالت کے ساتھ یہاں نظر آئیں گے۔',
  'Search by ID or notes': 'شناختی نمبر یا نوٹ سے تلاش کریں',
  'Clear search': 'تلاش صاف کریں',
  'No matches': 'کوئی نتیجہ نہیں ملا',
  'No child ID or note contains "{_query}".': 'کسی بچے کے شناختی نمبر یا نوٹ میں "{_query}" نہیں ملا۔',
  '{n} child': '{n} بچہ',
  '{n} children': '{n} بچے',
  '{n} found': '{n} ملے',
  'Delete {code}?': '{code} کو حذف کریں؟',
  'This permanently removes the profile and all of its measurements from this device. It cannot be undone.':
      'اس سے پروفائل اور اس کی تمام پیمائشیں اس فون سے ہمیشہ کے لیے مٹ جائیں گی۔ اسے واپس نہیں کیا جا سکتا۔',
  '{code} deleted': '{code} حذف ہو گیا',
  'Child profile': 'بچے کا پروفائل',
  'This profile could not be loaded.': 'یہ پروفائل لوڈ نہیں ہو سکا۔',
  'Profile not found': 'پروفائل نہیں ملا',
  'This child may have been deleted.': 'ممکن ہے یہ بچہ حذف کر دیا گیا ہو۔',
  'Age': 'عمر',
  '(approx.)': '(تقریباً)',
  'estimated': 'اندازاً',
  'Date of birth': 'تاریخِ پیدائش',
  'Registered': 'اندراج کی تاریخ',
  'Notes': 'نوٹس',
  'Measurements': 'پیمائشیں',
  'Height, weight and MUAC across visits': 'ہر ملاقات میں قد، وزن اور MUAC',
  '{n} visit': '{n} ملاقات',
  '{n} visits': '{n} ملاقاتیں',
  'Add measurement': 'پیمائش شامل کریں',
  'Measurements could not be loaded.': 'پیمائشیں لوڈ نہیں ہو سکیں۔',
  'No measurements yet. Add the first visit above.': 'ابھی کوئی پیمائش نہیں۔ اوپر سے پہلی ملاقات شامل کریں۔',

  // ---- Child form ----
  'Enter the date of birth': 'تاریخِ پیدائش درج کریں',
  'Date of birth cannot be in the future': 'تاریخِ پیدائش مستقبل کی نہیں ہو سکتی',
  'Only children and adolescents up to {years} years': 'صرف {years} سال تک کے بچے اور نوجوان',
  'Profile updated': 'پروفائل اپ ڈیٹ ہو گیا',
  'Could not save. Please try again.': 'محفوظ نہیں ہو سکا۔ براہِ کرم دوبارہ کوشش کریں۔',
  'Registered {code}': '{code} درج ہو گیا',
  'Edit {code}': '{code} میں ترمیم',
  'Sex': 'جنس',
  'Choose boy or girl': 'لڑکا یا لڑکی منتخب کریں',
  'Choose a date': 'تاریخ منتخب کریں',
  'Age today: {age}': 'آج کی عمر: {age}',
  'Date of birth is estimated': 'تاریخِ پیدائش اندازاً ہے',
  'Tick if the exact date is not known.': 'اگر درست تاریخ معلوم نہ ہو تو نشان لگائیں۔',
  'Notes (optional)': 'نوٹس (اختیاری)',
  'E.g. school class or area. Do not enter names or phone numbers.':
      'مثلاً اسکول کی جماعت یا علاقہ۔ نام یا فون نمبر درج نہ کریں۔',
  'Save changes': 'تبدیلیاں محفوظ کریں',
  'No names are stored. The child gets an anonymised ID such as NA-7K3P2Q. Write it on the child\'s paper record to find them again.':
      'کوئی نام محفوظ نہیں کیا جاتا۔ بچے کو ایک گمنام شناختی نمبر ملتا ہے، جیسے NA-7K3P2Q۔ دوبارہ تلاش کے لیے اسے بچے کے کاغذی ریکارڈ پر لکھ لیں۔',

  // ---- Follow-up reminders ----
  'Follow-up reminder': 'فالو اپ یاد دہانی',
  'Follow-up reminder set.': 'فالو اپ یاد دہانی مقرر ہو گئی۔',
  'Reminder saved, but notifications are turned off for Nashonuma-AI. Allow them in the phone\'s settings.':
      'یاد دہانی محفوظ ہو گئی، لیکن نشوونما اے آئی کے لیے نوٹیفکیشن بند ہیں۔ انہیں فون کی ترتیبات میں اجازت دیں۔',
  'Remind me to measure again': 'دوبارہ پیمائش کی یاد دہانی',
  'In 2 weeks': '2 ہفتے بعد',
  'In 1 month': '1 ماہ بعد',
  'In 3 months': '3 ماہ بعد',
  'Get a notification when this child is due for the next measurement.':
      'جب اس بچے کی اگلی پیمائش کا وقت ہو تو نوٹیفکیشن پائیں۔',
  'Set follow-up reminder': 'فالو اپ یاد دہانی مقرر کریں',
  'Due {date}': 'مقررہ تاریخ {date}',
  'Reminder on {date}': 'یاد دہانی: {date}',
  'Recording a new visit clears this reminder.': 'نئی ملاقات درج کرنے پر یہ یاد دہانی ختم ہو جاتی ہے۔',
  'Time to record measurements': 'پیمائش درج کرنے کا وقت',
  'Open Nashonuma-AI to record growth measurements.': 'نشوونما کی پیمائشیں درج کرنے کے لیے نشوونما اے آئی کھولیں۔',
  'Follow-up measurement due': 'فالو اپ پیمائش کا وقت',
  'A child is due for a follow-up measurement.': 'ایک بچے کی فالو اپ پیمائش کا وقت ہو گیا ہے۔',

  // ---- Reminders screen ----
  'Reminders': 'یاد دہانیاں',
  'Weekly reminder': 'ہفتہ وار یاد دہانی',
  'A notification to record growth measurements.': 'نشوونما کی پیمائش درج کرنے کے لیے نوٹیفکیشن۔',
  'Day': 'دن',
  'Time': 'وقت',
  'Reminder time': 'یاد دہانی کا وقت',
  'Reminder day': 'یاد دہانی کا دن',
  'Notifications are turned off for Nashonuma-AI. Allow them in the phone\'s settings to get reminders.':
      'نشوونما اے آئی کے لیے نوٹیفکیشن بند ہیں۔ یاد دہانیاں پانے کے لیے انہیں فون کی ترتیبات میں اجازت دیں۔',
  'Reminders never show a child\'s ID or name. To be reminded about one child, open their profile and set a follow-up reminder. Android may show a reminder a few minutes late to save battery.':
      'یاد دہانیوں میں بچے کا شناختی نمبر یا نام کبھی ظاہر نہیں ہوتا۔ کسی ایک بچے کی یاد دہانی کے لیے اس کا پروفائل کھول کر فالو اپ یاد دہانی مقرر کریں۔ بیٹری بچانے کے لیے اینڈرائیڈ یاد دہانی چند منٹ دیر سے دکھا سکتا ہے۔',
  'Weekly on {day} at {time}': 'ہر ہفتے {day} کو {time} بجے',
  'Weekly reminder is off': 'ہفتہ وار یاد دہانی بند ہے',

  // ---- Growth charts ----
  'The charts could not be loaded.': 'چارٹ لوڈ نہیں ہو سکے۔',
  '{sex} · age {age}': '{sex} · عمر {age}',
  'Reference: {reference}': 'حوالہ: {reference}',
  '{indicator} chart with {n} visit.': '{indicator} کا چارٹ، {n} ملاقات کے ساتھ۔',
  '{indicator} chart with {n} visits.': '{indicator} کا چارٹ، {n} ملاقاتوں کے ساتھ۔',
  'Latest z-score {z}.': 'تازہ ترین زیڈ اسکور {z}۔',
  'No visit can be plotted on this chart yet. It needs a height with a plausible value.':
      'اس چارٹ پر ابھی کوئی ملاقات نہیں دکھائی جا سکتی۔ اس کے لیے قد کی ایک قابلِ قبول قدر چاہیے۔',
  'No visit can be plotted on this chart yet. It needs a weight with a plausible value, and no oedema.':
      'اس چارٹ پر ابھی کوئی ملاقات نہیں دکھائی جا سکتی۔ اس کے لیے وزن کی ایک قابلِ قبول قدر چاہیے، اور سوجن نہیں ہونی چاہیے۔',
  'No visit can be plotted on this chart yet. It needs height and weight with plausible values, and no oedema.':
      'اس چارٹ پر ابھی کوئی ملاقات نہیں دکھائی جا سکتی۔ اس کے لیے قد اور وزن کی قابلِ قبول قدریں چاہییں، اور سوجن نہیں ہونی چاہیے۔',
  'No measurements yet. Add a visit to start this child\'s growth chart.':
      'ابھی کوئی پیمائش نہیں۔ اس بچے کا نشوونما چارٹ شروع کرنے کے لیے ملاقات شامل کریں۔',
  'Latest visit': 'تازہ ترین ملاقات',
  '{value} {unit} · z-score {z}': '{value} {unit} · زیڈ اسکور {z}',
  'Change since the previous visit: {change} SD': 'پچھلی ملاقات کے بعد تبدیلی: {change} معیاری انحراف (SD)',
  'Growth has dropped by about one SD or more since the previous visit. Re-check the measurements and review feeding and health.':
      'پچھلی ملاقات کے بعد نشوونما تقریباً ایک معیاری انحراف (SD) یا اس سے زیادہ گر گئی ہے۔ پیمائشیں دوبارہ جانچیں اور خوراک اور صحت کا جائزہ لیں۔',
  '{n} visit is not plotted: the value looks implausible or the child was outside the WHO ages.':
      '{n} ملاقات چارٹ پر نہیں دکھائی گئی: قدر ناقابلِ یقین لگتی ہے یا بچہ عالمی ادارہ صحت کی عمروں سے باہر تھا۔',
  '{n} visits are not plotted: the value looks implausible or the child was outside the WHO ages.':
      '{n} ملاقاتیں چارٹ پر نہیں دکھائی گئیں: قدریں ناقابلِ یقین لگتی ہیں یا بچہ عالمی ادارہ صحت کی عمروں سے باہر تھا۔',
  'Median': 'وسطانیہ',
  'This child': 'یہ بچہ',
  'Age {age}': 'عمر {age}',
  'WHO has no weight-for-age reference above 10 years. Use BMI-for-age instead.':
      'عالمی ادارہ صحت کے پاس 10 سال سے اوپر عمر کے مطابق وزن کا کوئی حوالہ نہیں۔ اس کی جگہ عمر کے مطابق BMI دیکھیں۔',
  'This child is older than the WHO reference ages.': 'یہ بچہ عالمی ادارہ صحت کے حوالہ جاتی عمر کے دائرے سے بڑا ہے۔',

  // ---- Lock screen and PIN ----
  'Too many wrong attempts.': 'بہت زیادہ غلط کوششیں۔',
  'Wrong PIN. {n} try left before a pause.': 'غلط PIN۔ وقفے سے پہلے {n} کوشش باقی ہے۔',
  'Wrong PIN. {n} tries left before a pause.': 'غلط PIN۔ وقفے سے پہلے {n} کوششیں باقی ہیں۔',
  'Forgot your PIN?': 'PIN بھول گئے؟',
  'The PIN cannot be recovered. The only way to use the app again is to erase all children and measurements stored on this device and start fresh.':
      'PIN واپس حاصل نہیں کیا جا سکتا۔ ایپ دوبارہ استعمال کرنے کا واحد طریقہ یہ ہے کہ اس فون پر محفوظ تمام بچوں اور پیمائشوں کو مٹا کر نئے سرے سے شروع کیا جائے۔',
  'Erase data': 'ڈیٹا مٹائیں',
  'Erase everything?': 'سب کچھ مٹا دیں؟',
  'All child profiles and measurements will be permanently deleted. This cannot be undone.':
      'تمام بچوں کے پروفائل اور پیمائشیں ہمیشہ کے لیے حذف ہو جائیں گی۔ اسے واپس نہیں کیا جا سکتا۔',
  'Keep data': 'ڈیٹا رکھیں',
  'Erase everything': 'سب کچھ مٹائیں',
  'All data erased. App lock is off.': 'تمام ڈیٹا مٹ گیا۔ ایپ لاک بند ہے۔',
  'Try again in {time}.': '{time} بعد دوبارہ کوشش کریں۔',
  'Enter your {n}-digit PIN': 'اپنا {n} ہندسوں کا PIN درج کریں',
  'Locked': 'مقفل',
  'Forgot PIN?': 'PIN بھول گئے؟',
  'Set up app lock': 'ایپ لاک لگائیں',
  'Change PIN': 'PIN تبدیل کریں',
  'Turn off app lock': 'ایپ لاک بند کریں',
  'Enter your current PIN': 'اپنا موجودہ PIN درج کریں',
  'Choose a {n}-digit PIN': '{n} ہندسوں کا PIN منتخب کریں',
  'Enter the same PIN again': 'وہی PIN دوبارہ درج کریں',
  'Too many wrong attempts. Try again in {time}.': 'بہت زیادہ غلط کوششیں۔ {time} بعد دوبارہ کوشش کریں۔',
  'Wrong PIN. {n} try left.': 'غلط PIN۔ {n} کوشش باقی ہے۔',
  'Wrong PIN. {n} tries left.': 'غلط PIN۔ {n} کوششیں باقی ہیں۔',
  'That PIN is too easy to guess. Avoid repeated or sequential digits.':
      'یہ PIN اندازہ لگانے کے لیے بہت آسان ہے۔ دہرائے ہوئے یا ترتیب وار ہندسوں سے بچیں۔',
  'The PINs did not match. Please start again.': 'دونوں PIN ایک جیسے نہیں تھے۔ براہِ کرم دوبارہ شروع کریں۔',
  'You will need it every time you open the app.': 'ایپ کھولتے وقت ہر بار آپ کو اس کی ضرورت ہوگی۔',
  '{entered} of {total} digits entered': '{total} میں سے {entered} ہندسے درج ہوئے',

  // ---- Settings ----
  'Preferences': 'ترجیحات',
  'Language': 'زبان',
  'Security': 'تحفظ',
  'About': 'تعارف',
  'Version {appVersion}': 'ورژن {appVersion}',
  'Final Year Project · Thal University Bhakkar': 'فائنل ایئر پراجیکٹ · تھل یونیورسٹی بھکر',
  'Growth references': 'نشوونما کے حوالہ جات',
  'WHO 2006 standards and 2007 reference': 'عالمی ادارہ صحت کے 2006 کے معیار اور 2007 کا حوالہ',
  'Privacy & data': 'رازداری اور ڈیٹا',
  'Children are identified by anonymised IDs, not names. Records are kept only in this app\'s private storage on this device. They are excluded from Android cloud backup and phone-to-phone transfer, and are only shared when you export a report yourself. Turn on App lock to require a PIN.':
      'بچوں کی شناخت ناموں سے نہیں بلکہ گمنام شناختی نمبروں سے ہوتی ہے۔ ریکارڈ صرف اس فون پر ایپ کی نجی جگہ میں رکھا جاتا ہے۔ یہ اینڈرائیڈ کے کلاؤڈ بیک اپ اور فون سے فون منتقلی میں شامل نہیں ہوتا، اور صرف اسی وقت شیئر ہوتا ہے جب آپ خود رپورٹ ایکسپورٹ کریں۔ PIN لازمی کرنے کے لیے ایپ لاک آن کریں۔',
  'Z-scores and categories follow the World Health Organization:\n\n• Birth to under 5 years: WHO Child Growth Standards (2006).\n• 5 to under 19 years: WHO Growth Reference (2007).\n• Acute malnutrition at 6–59 months also uses MUAC: below 11.5 cm is severe, below 12.5 cm is moderate.\n\nResults are screening support. They are not a diagnosis.':
      'زیڈ اسکور اور زمرے عالمی ادارہ صحت کے مطابق ہیں:\n\n• پیدائش سے 5 سال سے کم: عالمی ادارہ صحت کے بچوں کی نشوونما کے معیار (2006)۔\n• 5 سے 19 سال سے کم: عالمی ادارہ صحت کا نشوونما حوالہ (2007)۔\n• 6 سے 59 ماہ میں حاد غذائی قلت کے لیے MUAC بھی استعمال ہوتا ہے: 11.5 سینٹی میٹر سے کم شدید اور 12.5 سینٹی میٹر سے کم درمیانی ہے۔\n\nنتائج صرف اسکریننگ میں مدد ہیں۔ یہ تشخیص نہیں ہیں۔',
  'View introduction again': 'تعارف دوبارہ دیکھیں',
  'Immediately': 'فوراً',
  '{n} minute in the background': 'پس منظر میں {n} منٹ',
  '{n} minutes in the background': 'پس منظر میں {n} منٹ',
  'Every time the app is reopened': 'ایپ دوبارہ کھولنے پر ہر بار',
  'After {delay}': '{delay} کے بعد',
  'App lock is on': 'ایپ لاک آن ہے',
  'App lock is off': 'ایپ لاک بند ہے',
  'Ask for PIN': 'PIN کب مانگا جائے',
  'App lock': 'ایپ لاک',
  'A {n}-digit PIN is required': '{n} ہندسوں کا PIN درکار ہوگا',
  'Protect child records with a PIN': 'بچوں کے ریکارڈ کو PIN سے محفوظ کریں',
  'PIN changed': 'PIN تبدیل ہو گیا',
  'Hide in recent apps': 'حالیہ ایپس میں چھپائیں',
  'Also blocks screenshots of the app': 'ایپ کے اسکرین شاٹ بھی روکتا ہے',
  'No reports yet': 'ابھی کوئی رپورٹ نہیں',
  'Once children have been screened, you can create PDF reports and export data as CSV from here.':
      'بچوں کی اسکریننگ ہو جانے کے بعد آپ یہاں سے PDF رپورٹس بنا سکیں گے اور ڈیٹا CSV میں ایکسپورٹ کر سکیں گے۔',
  'Screening support only': 'صرف اسکریننگ میں مدد',
  'Nashonuma-AI supports growth monitoring and nutritional screening. It does not diagnose or treat any condition. Results must be confirmed by a qualified health professional.':
      'نشوونما اے آئی بچوں کی نشوونما کی نگرانی اور غذائی اسکریننگ میں مدد دیتی ہے۔ یہ کسی بیماری کی تشخیص یا علاج نہیں کرتی۔ نتائج کی تصدیق کسی مستند ماہرِ صحت سے کروانا ضروری ہے۔',

  // ---- Measurement form and detail ----
  'Measurement date': 'پیمائش کی تاریخ',
  'Measurement updated': 'پیمائش اپ ڈیٹ ہو گئی',
  'Measurement saved': 'پیمائش محفوظ ہو گئی',
  'Please check': 'براہِ کرم جانچ لیں',
  'Save anyway': 'پھر بھی محفوظ کریں',
  'Delete this measurement?': 'یہ پیمائش حذف کریں؟',
  'The visit on {date} will be removed permanently.': '{date} کی ملاقات ہمیشہ کے لیے ہٹا دی جائے گی۔',
  'Measurement deleted': 'پیمائش حذف ہو گئی',
  'Edit measurement': 'پیمائش میں ترمیم',
  '{sex} · age on this date: {age}': '{sex} · اس تاریخ پر عمر: {age}',
  'Date of measurement': 'پیمائش کی تاریخ',
  'Height or length': 'قد یا لمبائی',
  'Lying down': 'لیٹ کر',
  'Standing': 'کھڑے ہو کر',
  'WHO: length lying down under 2 years, standing height from 2 years.':
      'عالمی ادارہ صحت: 2 سال سے کم عمر میں لیٹ کر لمبائی، 2 سال سے کھڑے ہو کر قد۔',
  'Length': 'لمبائی',
  'Height': 'قد',
  'Weight': 'وزن',
  'MUAC (mid-upper arm)': 'MUAC (بازو کے درمیانی حصے کا گھیرا)',
  'MUAC cut-offs apply to 6–59 months; optional at this age.': 'MUAC کی حدیں 6 سے 59 ماہ پر لاگو ہوتی ہیں؛ اس عمر میں اختیاری ہے۔',
  'Enter at least one of height, weight or MUAC': 'قد، وزن یا MUAC میں سے کم از کم ایک درج کریں',
  'Bilateral pitting oedema': 'دونوں پاؤں میں گڑھا پڑنے والی سوجن',
  'Press both feet with your thumbs for 3 seconds. Oedema is present if a dent remains on both feet.':
      'دونوں پاؤں کو انگوٹھوں سے 3 سیکنڈ تک دبائیں۔ اگر دونوں پاؤں پر گڑھا رہ جائے تو سوجن موجود ہے۔',
  'E.g. child was unwell, measured with clothes on': 'مثلاً بچہ بیمار تھا، کپڑوں سمیت پیمائش کی گئی',
  'Save measurement': 'پیمائش محفوظ کریں',
  'Growth assessment': 'نشوونما کا جائزہ',
  'This assessment could not be loaded.': 'یہ جائزہ لوڈ نہیں ہو سکا۔',
  'Measurement not found': 'پیمائش نہیں ملی',
  'This visit may have been deleted.': 'ممکن ہے یہ ملاقات حذف کر دی گئی ہو۔',
  '{date} · age {age}': '{date} · عمر {age}',
  'WHO indicators': 'عالمی ادارہ صحت کے اشاریے',
  'Z-scores compare the child with the WHO reference': 'زیڈ اسکور بچے کا موازنہ عالمی ادارہ صحت کے حوالے سے کرتے ہیں',
  'Reference: {label}': 'حوالہ: {label}',
  'Screening result': 'اسکریننگ کا نتیجہ',
  'Also: {concerns}': 'نیز: {concerns}',
  ', ': '، ',
  'Some z-scores are biologically implausible, which usually means a measurement or date was entered wrongly. Please re-measure and correct this visit.':
      'کچھ زیڈ اسکور حیاتیاتی طور پر ناممکن ہیں، جس کا عموماً مطلب ہے کہ کوئی پیمائش یا تاریخ غلط درج ہوئی ہے۔ براہِ کرم دوبارہ پیمائش کریں اور یہ ملاقات درست کریں۔',
  'MUAC-for-age z = {z}': 'عمر کے مطابق MUAC زیڈ = {z}',
  'Length (lying down)': 'لمبائی (لیٹ کر)',
  'Height (standing)': 'قد (کھڑے ہو کر)',
  '{value} cm after WHO adjustment': 'عالمی ادارہ صحت کی درستی کے بعد {value} cm',
  'MUAC': 'MUAC',
  'BMI': 'BMI',
  'Bilateral oedema': 'دونوں پاؤں کی سوجن',
  'Present': 'موجود',
  'Not present': 'موجود نہیں',
  'Recorded values': 'درج شدہ قدریں',
  'Which child are you measuring?': 'آپ کس بچے کی پیمائش کر رہے ہیں؟',
  'Whose growth chart?': 'کس کا نشوونما چارٹ؟',
  'Register a child first.': 'پہلے کسی بچے کا اندراج کریں۔',
  'Z-score {z} on a scale from -4 to +4': 'زیڈ اسکور {z}، پیمانہ -4 سے +4',

  // ---- Measurement checks (validation and warnings) ----
  'Enter a number': 'کوئی عدد درج کریں',
  'Must be between {min} and {max} {unit}': '{min} اور {max} {unit} کے درمیان ہونا چاہیے',
  'Enter the measurement date': 'پیمائش کی تاریخ درج کریں',
  'Date cannot be in the future': 'تاریخ مستقبل کی نہیں ہو سکتی',
  'Date is before the child\'s date of birth': 'تاریخ بچے کی تاریخِ پیدائش سے پہلے کی ہے',
  'The child was over {years} years on this date': 'اس تاریخ پر بچے کی عمر {years} سال سے زیادہ تھی',
  'WHO recommends measuring length lying down for children under 2 years.':
      'عالمی ادارہ صحت 2 سال سے کم عمر بچوں کی لمبائی لیٹا کر ناپنے کی سفارش کرتا ہے۔',
  'WHO recommends measuring standing height from 2 years of age.':
      'عالمی ادارہ صحت 2 سال کی عمر سے کھڑے ہو کر قد ناپنے کی سفارش کرتا ہے۔',
  'MUAC screening cut-offs apply to children aged 6–59 months; this child was {months} months old.':
      'MUAC اسکریننگ کی حدیں 6 سے 59 ماہ کے بچوں پر لاگو ہوتی ہیں؛ اس بچے کی عمر {months} ماہ تھی۔',
  'Height is {diff} cm less than at the previous visit ({previous} cm). Children do not get shorter; please re-measure.':
      'قد پچھلی ملاقات ({previous} cm) سے {diff} cm کم ہے۔ بچوں کا قد کم نہیں ہوتا؛ براہِ کرم دوبارہ ناپیں۔',
  'Weight changed by more than 20% since the previous visit ({previous} kg). Please check the scale reading.':
      'پچھلی ملاقات ({previous} kg) کے بعد وزن میں 20 فیصد سے زیادہ تبدیلی آئی ہے۔ براہِ کرم ترازو کی ریڈنگ جانچیں۔',

  // ---- WHO indicators and classification ----
  'Height-for-age': 'عمر کے مطابق قد',
  'Weight-for-age': 'عمر کے مطابق وزن',
  'Weight-for-height': 'قد کے مطابق وزن',
  'BMI-for-age': 'عمر کے مطابق BMI',
  'Stunting': 'قد کی کمی',
  'Underweight': 'کم وزن',
  'Wasting': 'دبلا پن (ویسٹنگ)',
  'Thinness / overweight': 'دبلا پن / زیادہ وزن',
  'Acute malnutrition': 'حاد غذائی قلت',
  'WHO Child Growth Standards (2006)': 'عالمی ادارہ صحت کے بچوں کی نشوونما کے معیار (2006)',
  'WHO Growth Reference (2007)': 'عالمی ادارہ صحت کا نشوونما حوالہ (2007)',
  'Outside WHO reference range': 'عالمی ادارہ صحت کے حوالہ جاتی دائرے سے باہر',
  'Outside the WHO reference range (0–19 years)': 'عالمی ادارہ صحت کے حوالہ جاتی دائرے سے باہر (0 تا 19 سال)',
  'Severely stunted': 'شدید طور پر قد کی کمی',
  'Stunted': 'قد کی کمی',
  'Very tall for age': 'عمر کے لحاظ سے بہت لمبا',
  'Normal': 'نارمل',
  'Severely underweight': 'شدید کم وزن',
  'Heavy for age': 'عمر کے لحاظ سے بھاری',
  'Check measurement': 'پیمائش جانچیں',
  'Severe acute malnutrition': 'شدید حاد غذائی قلت',
  'Moderate acute malnutrition': 'درمیانی حاد غذائی قلت',
  'Bilateral oedema: needs medical assessment': 'دونوں پاؤں کی سوجن: طبی معائنہ ضروری ہے',
  'Within normal range': 'نارمل حد کے اندر',
  'Check the measurements': 'پیمائشیں جانچیں',
  'Not enough data for a WHO assessment': 'عالمی ادارہ صحت کے جائزے کے لیے کافی معلومات نہیں',
  'Severe wasting': 'شدید دبلا پن',
  'Moderate wasting': 'درمیانی دبلا پن',
  'Obese': 'موٹاپا',
  'Overweight': 'زیادہ وزن',
  'Possible risk of overweight': 'زیادہ وزن کا ممکنہ خطرہ',
  'Severe thinness': 'شدید دبلا پن',
  'Thinness': 'دبلا پن',
  'Obesity': 'موٹاپا',

  // ---- AI screening ----
  'AI screening support': 'مصنوعی ذہانت سے اسکریننگ میں مدد',
  'Provisional': 'عبوری',
  'A second opinion from a small model trained on U.S. survey data. It supports, but never replaces, the WHO result above.':
      'امریکی سروے ڈیٹا پر تربیت یافتہ ایک چھوٹے ماڈل کی دوسری رائے۔ یہ اوپر دیے گئے عالمی ادارہ صحت کے نتیجے کی مدد کرتی ہے، اس کی جگہ نہیں لیتی۔',
  'About these models': 'ان ماڈلز کے بارے میں',
  'Using {inputs}': '{inputs} کی بنیاد پر',
  'Height and weight': 'قد اور وزن',
  'Height and MUAC': 'قد اور MUAC',
  'Pattern suggests': 'رجحان ظاہر کرتا ہے',
  'Possible thinness': 'ممکنہ دبلا پن',
  'Normal BMI range': 'نارمل BMI کی حد',
  'Possible overweight': 'ممکنہ زیادہ وزن',
  'Thin': 'دبلا',
  'Low confidence: the model is not clearly favouring one category.':
      'کم اعتماد: ماڈل واضح طور پر کسی ایک زمرے کو ترجیح نہیں دے رہا۔',
  'Matches the WHO BMI-for-age result ({status}).': 'عالمی ادارہ صحت کے عمر کے مطابق BMI کے نتیجے ({status}) سے مطابقت رکھتا ہے۔',
  'Differs from the WHO BMI-for-age result ({status}). Follow the WHO result and re-check the measurements.':
      'عالمی ادارہ صحت کے عمر کے مطابق BMI کے نتیجے ({status}) سے مختلف ہے۔ عالمی ادارہ صحت کے نتیجے پر عمل کریں اور پیمائشیں دوبارہ جانچیں۔',
  'No WHO BMI-for-age result to compare with for this visit.':
      'اس ملاقات کے لیے موازنے کو عمر کے مطابق BMI کا کوئی نتیجہ موجود نہیں۔',
  '{status} {percent} percent': '{status} {percent} فیصد',
  'Both models are random forests that run on this phone. They learn to place a child in the thin, normal or overweight BMI-for-age category from age, sex and body measurements.':
      'دونوں ماڈل رینڈم فاریسٹ ہیں جو اسی فون پر چلتے ہیں۔ یہ عمر، جنس اور جسمانی پیمائشوں سے بچے کو عمر کے مطابق BMI کے دبلا، نارمل یا زیادہ وزن والے زمرے میں رکھنا سیکھتے ہیں۔',
  'Trained on {records} {source} records ({date}).\nTest accuracy {accuracy}, macro F1 {f1}.\nAges {min} to {max} months.':
      '{records} {source} ریکارڈز پر تربیت ({date})۔\nٹیسٹ کی درستگی {accuracy}، میکرو F1 {f1}۔\nعمریں {min} سے {max} ماہ۔',
  'Label used': 'استعمال ہونے والا لیبل',
  'WHO BMI-for-age: thin z<-2; overweight z>+2 (<5y) or z>+1 (5-19y); else normal':
      'عالمی ادارہ صحت کا عمر کے مطابق BMI: دبلا زیڈ<-2؛ زیادہ وزن زیڈ>+2 (5 سال سے کم) یا زیڈ>+1 (5 تا 19 سال)؛ باقی نارمل',
  'Limits': 'حدود',
  '• Provisional: trained on NHANES (U.S.) data, not yet validated for Pakistani children.\n• Thinness is the least reliable category because very few thin children were in the test data.\n• Height-and-weight results mirror a WHO calculation; the WHO result is the one to act on.\n• Screening support only, not a diagnosis.':
      '• عبوری: NHANES (امریکی) ڈیٹا پر تربیت یافتہ ہے، پاکستانی بچوں کے لیے ابھی جانچا نہیں گیا۔\n• دبلا پن سب سے کم قابلِ اعتماد زمرہ ہے کیونکہ ٹیسٹ ڈیٹا میں بہت کم دبلے بچے تھے۔\n• قد اور وزن کے نتائج عالمی ادارہ صحت کے حساب کی نقل ہیں؛ عمل عالمی ادارہ صحت کے نتیجے پر کریں۔\n• صرف اسکریننگ میں مدد، تشخیص نہیں۔',
  'AI screening starts at 24 months of age because the models were trained on children from 2 years. For this age, the WHO result above is the screening result.':
      'مصنوعی ذہانت کی اسکریننگ 24 ماہ کی عمر سے شروع ہوتی ہے کیونکہ ماڈل 2 سال سے اوپر کے بچوں پر تربیت یافتہ ہیں۔ اس عمر کے لیے اوپر دیا گیا عالمی ادارہ صحت کا نتیجہ ہی اسکریننگ کا نتیجہ ہے۔',
  'AI screening covers ages 2 to under 19 years.': 'مصنوعی ذہانت کی اسکریننگ 2 سے 19 سال سے کم عمر کے لیے ہے۔',
  'AI screening is not used when oedema is present.': 'سوجن کی موجودگی میں مصنوعی ذہانت کی اسکریننگ استعمال نہیں ہوتی۔',
  'AI screening is not used while a measurement looks implausible. Please re-check it.':
      'جب تک کوئی پیمائش ناقابلِ یقین لگے، مصنوعی ذہانت کی اسکریننگ استعمال نہیں ہوتی۔ براہِ کرم اسے دوبارہ جانچیں۔',
  'AI screening needs height together with weight or MUAC.':
      'مصنوعی ذہانت کی اسکریننگ کے لیے قد کے ساتھ وزن یا MUAC درکار ہے۔',

  // ---- PDF report ----
  'Growth report': 'نشوونما رپورٹ',
  'Child ID': 'بچے کا شناختی نمبر',
  'Generated on {date}': 'تیار کردہ: {date}',
  'Latest assessment': 'تازہ ترین جائزہ',
  'Indicator': 'اشاریہ',
  'Z-score': 'زیڈ اسکور',
  'Result': 'نتیجہ',
  'Date': 'تاریخ',
  'Using {inputs}: {status} ({percent}%)': '{inputs} کی بنیاد پر: {status} ({percent} فیصد)',
  'HAZ height-for-age, WAZ weight-for-age, WHZ weight-for-height and BAZ BMI-for-age z-scores. A dash means the value could not be calculated.':
      'HAZ عمر کے مطابق قد، WAZ عمر کے مطابق وزن، WHZ قد کے مطابق وزن اور BAZ عمر کے مطابق BMI کے زیڈ اسکور۔ ڈیش کا مطلب ہے کہ قدر کا حساب نہیں لگایا جا سکا۔',

  // ---- Reports screen ----
  'Export all data': 'تمام ڈیٹا ایکسپورٹ کریں',
  'One CSV file with every visit of every child: anonymised ID, age, measurements and WHO z-scores, for spreadsheets and analysis. Dates of birth and notes are left out.':
      'ایک CSV فائل جس میں ہر بچے کی ہر ملاقات شامل ہے: گمنام شناختی نمبر، عمر، پیمائشیں اور عالمی ادارہ صحت کے زیڈ اسکور، اسپریڈ شیٹ اور تجزیے کے لیے۔ تاریخِ پیدائش اور نوٹس شامل نہیں کیے جاتے۔',
  'Export CSV': 'CSV ایکسپورٹ کریں',
  'Child reports': 'بچوں کی رپورٹس',
  'Choose a child to create a PDF report with the latest WHO result, all visits and growth charts.':
      'کسی بچے کا انتخاب کریں تاکہ تازہ ترین عالمی ادارہ صحت کے نتیجے، تمام ملاقاتوں اور نشوونما کے چارٹ کے ساتھ PDF رپورٹ بن سکے۔',
  'Growth report for {code}': '{code} کی نشوونما رپورٹ',
  'Share report': 'رپورٹ شیئر کریں',
  'Share the PDF with another app': 'PDF کسی دوسری ایپ کے ساتھ شیئر کریں',
  'Print or save as PDF': 'پرنٹ کریں یا PDF محفوظ کریں',
  'Preview the report, then print it or save it on the phone':
      'رپورٹ دیکھیں، پھر اسے پرنٹ کریں یا فون میں محفوظ کریں',
  'Share child data?': 'بچوں کا ڈیٹا شیئر کریں؟',
  'The file contains growth data about children, identified only by their anonymised IDs. Share it only with people who are allowed to see it.':
      'اس فائل میں بچوں کی نشوونما کا ڈیٹا ہے جن کی شناخت صرف گمنام شناختی نمبروں سے ہوتی ہے۔ اسے صرف انہی لوگوں کے ساتھ شیئر کریں جنہیں اسے دیکھنے کی اجازت ہے۔',
  'Continue': 'جاری رکھیں',
  'This child has no measurements yet. Add a visit first.':
      'اس بچے کی ابھی کوئی پیمائش نہیں۔ پہلے ایک ملاقات شامل کریں۔',
  'The report could not be created. Please try again.': 'رپورٹ نہیں بن سکی۔ براہِ کرم دوبارہ کوشش کریں۔',
  'There are no measurements to export yet.': 'ایکسپورٹ کرنے کے لیے ابھی کوئی پیمائش نہیں۔',
  'Creating the report…': 'رپورٹ بن رہی ہے…',
};
