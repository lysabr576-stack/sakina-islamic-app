// أسماء كتب الحديث والأقسام بالإنجليزية (id ← (العنوان، المؤلف)).
const Map<String, (String, String)> kEnHadithBooks = {
  'bukhari': ('Sahih al-Bukhari', 'Imam al-Bukhari'),
  'muslim': ('Sahih Muslim', 'Imam Muslim'),
  'abudawud': ('Sunan Abi Dawud', 'Imam Abu Dawud'),
  'tirmidhi': ("Jami' at-Tirmidhi", 'Imam at-Tirmidhi'),
  'nasai': ("Sunan an-Nasa'i", "Imam an-Nasa'i"),
  'ibnmajah': ('Sunan Ibn Majah', 'Imam Ibn Majah'),
  'malik': ("Muwatta' Imam Malik", 'Imam Malik'),
  'nawawi': ("An-Nawawi's Forty Hadith", 'Imam an-Nawawi'),
  'qudsi': ('Hadith Qudsi', 'Selected Hadith Qudsi'),
};

const Map<String, String> kEnEras = {
  'قبل البعثة': 'Before the Prophethood',
  'العهد المكي': 'The Makkan Period',
  'العهد المدني': 'The Madinan Period',
  'الصحابة والخلفاء': 'The Companions and Caliphs',
  'من أعلام الصحابة': 'Prominent Companions',
  'من أعلام التابعين': 'Prominent Tabi\'in',
};

const Map<String, String> kEnGrades = {
  'صحيح': 'Sahih',
  'حسن': 'Hasan',
  'ضعيف': "Da'if",
  'موضوع': 'Fabricated',
};
