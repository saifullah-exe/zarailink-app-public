/// Province → district → tehsil choices for the profile form.
/// A short list of major areas; extend as the service grows.
const Map<String, Map<String, List<String>>> pkLocations = {
  'Punjab': {
    'Lahore':     ['Lahore City', 'Shalimar', 'Raiwind'],
    'Faisalabad': ['Faisalabad City', 'Chak Jhumra', 'Samundri'],
    'Rawalpindi': ['Rawalpindi City', 'Taxila', 'Gujar Khan'],
    'Multan':     ['Multan City', 'Shujabad', 'Jalalpur Pirwala'],
    'Gujranwala': ['Gujranwala City', 'Wazirabad', 'Kamoke'],
  },
  'Sindh': {
    'Karachi':    ['Karachi East', 'Karachi West', 'Karachi Central'],
    'Hyderabad':  ['Hyderabad City', 'Latifabad', 'Qasimabad'],
    'Sukkur':     ['Sukkur City', 'Rohri', 'Pano Aqil'],
  },
  'KPK': {
    'Peshawar': ['Peshawar City', 'Chamkani', 'Mattani'],
    'Mardan':   ['Mardan City', 'Katlang', 'Rustam'],
    'Swat':     ['Mingora', 'Matta', 'Khwazakhela'],
  },
  'Balochistan': {
    'Quetta': ['Quetta City', 'Mastung', 'Kuchlak'],
    'Gwadar': ['Gwadar City', 'Ormara', 'Pasni'],
  },
  'Islamabad': {
    'Islamabad': ['Urban', 'Rural'],
  },
  'AJK': {
    'Muzaffarabad': ['Muzaffarabad City', 'Hattian Bala', 'Neelum'],
    'Mirpur':       ['Mirpur City', 'Dadyal', 'Bhimber'],
  },
  'Gilgit-Baltistan': {
    'Gilgit': ['Gilgit City', 'Nomal', 'Danyore'],
    'Skardu': ['Skardu City', 'Shigar', 'Rondu'],
  },
};
