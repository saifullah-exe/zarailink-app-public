// Where a listing can be picked up from, and which districts each crop is
// actually grown in, so a listing can't say "cotton from Islamabad".
//
// Districts are the API value written into pickup_location
// ("Multan, Punjab"); Urdu names live in app_strings as `v:<district>`.
// Crop lists follow Pakistan's known crop zones (cotton belt, rice belt, Thal,
// Balochistan uplands...), main producers first; the first ones are
// suggested to the farmer. They are approximate: have an agriculture officer
// check them, and add a district rather than block a real farmer. A crop
// missing from [_grownIn] is grown in nearly every district (most
// vegetables), so it is allowed everywhere.

/// Province -> districts on the create-listing form, A to Z.
const listingCities = <String, List<String>>{
  'Punjab': [
    'Attock', 'Bahawalnagar', 'Bahawalpur', 'Bhakkar', 'Chakwal', 'Chiniot',
    'Dera Ghazi Khan', 'Faisalabad', 'Gujranwala', 'Gujrat', 'Hafizabad',
    'Jhang', 'Jhelum', 'Kasur', 'Khanewal', 'Khushab', 'Lahore', 'Layyah',
    'Lodhran', 'Mandi Bahauddin', 'Mianwali', 'Multan', 'Muzaffargarh',
    'Nankana Sahib', 'Narowal', 'Okara', 'Pakpattan', 'Rahim Yar Khan',
    'Rajanpur', 'Rawalpindi', 'Sahiwal', 'Sargodha', 'Sheikhupura', 'Sialkot',
    'Toba Tek Singh', 'Vehari',
  ],
  'Sindh': [
    'Badin', 'Dadu', 'Ghotki', 'Hyderabad', 'Jacobabad', 'Jamshoro', 'Karachi',
    'Kashmore', 'Khairpur', 'Larkana', 'Matiari', 'Mirpur Khas',
    'Naushahro Feroze', 'Qambar Shahdadkot', 'Sanghar', 'Shaheed Benazirabad',
    'Shikarpur', 'Sujawal', 'Sukkur', 'Tando Allahyar', 'Tando Muhammad Khan',
    'Tharparkar', 'Thatta', 'Umerkot',
  ],
  'KPK': [
    'Abbottabad', 'Bajaur', 'Bannu', 'Buner', 'Charsadda', 'Chitral',
    'Dera Ismail Khan', 'Dir', 'Haripur', 'Karak', 'Kohat', 'Lakki Marwat',
    'Malakand', 'Mansehra', 'Mardan', 'Nowshera', 'Peshawar', 'Swabi', 'Swat',
  ],
  'Balochistan': [
    'Gwadar', 'Jaffarabad', 'Jhal Magsi', 'Kachhi', 'Kalat', 'Kech', 'Kharan',
    'Khuzdar', 'Killa Saifullah', 'Lasbela', 'Loralai', 'Mastung', 'Nasirabad',
    'Panjgur', 'Pishin', 'Quetta', 'Sibi', 'Zhob', 'Ziarat',
  ],
  'Federal': ['Islamabad'],
};

/// The province a listing district belongs to, or null if unknown.
String? provinceOf(String district) {
  for (final e in listingCities.entries) {
    if (e.value.contains(district)) return e.key;
  }
  return null;
}

/// Wheat is sown almost everywhere; only these have no real wheat area.
const _noWheat = {'Karachi', 'Gwadar'};

/// Crop -> districts where it is grown commercially, biggest first.
const _grownIn = <String, List<String>>{
  'Rice': [
    'Sheikhupura', 'Gujranwala', 'Larkana', 'Qambar Shahdadkot', 'Sialkot',
    'Hafizabad', 'Narowal', 'Jacobabad', 'Shikarpur', 'Nasirabad', 'Jaffarabad',
    'Mandi Bahauddin', 'Kasur', 'Nankana Sahib', 'Gujrat', 'Lahore', 'Okara',
    'Chiniot', 'Jhang', 'Faisalabad', 'Toba Tek Singh', 'Sargodha', 'Pakpattan',
    'Kashmore', 'Dadu', 'Badin', 'Thatta', 'Sujawal', 'Tando Muhammad Khan',
    'Khairpur', 'Sukkur', 'Jhal Magsi', 'Swat', 'Malakand', 'Dir',
    'Dera Ismail Khan',
  ],
  'Cotton': [
    'Rahim Yar Khan', 'Bahawalpur', 'Multan', 'Khanewal', 'Vehari', 'Sanghar',
    'Lodhran', 'Bahawalnagar', 'Muzaffargarh', 'Dera Ghazi Khan', 'Rajanpur',
    'Mirpur Khas', 'Khairpur', 'Ghotki', 'Shaheed Benazirabad', 'Layyah',
    'Bhakkar', 'Sahiwal', 'Pakpattan', 'Toba Tek Singh', 'Jhang', 'Faisalabad',
    'Umerkot', 'Tando Allahyar', 'Matiari', 'Hyderabad', 'Naushahro Feroze',
    'Sukkur', 'Badin', 'Tando Muhammad Khan', 'Lasbela', 'Nasirabad',
    'Jaffarabad', 'Sibi', 'Dera Ismail Khan',
  ],
  'Sugarcane': [
    'Rahim Yar Khan', 'Faisalabad', 'Jhang', 'Sargodha', 'Badin', 'Mardan',
    'Toba Tek Singh', 'Sheikhupura', 'Kasur', 'Okara', 'Chiniot', 'Bhakkar',
    'Layyah', 'Muzaffargarh', 'Khushab', 'Mianwali', 'Sahiwal', 'Pakpattan',
    'Bahawalpur', 'Bahawalnagar', 'Mandi Bahauddin', 'Gujranwala', 'Hafizabad',
    'Nankana Sahib', 'Rajanpur', 'Dera Ghazi Khan', 'Lodhran', 'Gujrat',
    'Thatta', 'Sujawal', 'Tando Muhammad Khan', 'Hyderabad', 'Matiari',
    'Tando Allahyar', 'Mirpur Khas', 'Sanghar', 'Shaheed Benazirabad',
    'Naushahro Feroze', 'Khairpur', 'Ghotki', 'Sukkur', 'Charsadda',
    'Peshawar', 'Nowshera', 'Swabi', 'Dera Ismail Khan',
  ],
  'Maize': [
    'Sahiwal', 'Okara', 'Pakpattan', 'Swat', 'Mardan', 'Dir', 'Mansehra',
    'Faisalabad', 'Kasur', 'Vehari', 'Khanewal', 'Toba Tek Singh', 'Jhang',
    'Sheikhupura', 'Chiniot', 'Bahawalnagar', 'Rawalpindi', 'Attock',
    'Jhelum', 'Abbottabad', 'Charsadda', 'Peshawar', 'Swabi', 'Nowshera',
    'Buner', 'Malakand', 'Haripur', 'Bajaur', 'Chitral', 'Islamabad',
  ],
  'Barley': [
    'Quetta', 'Pishin', 'Kalat', 'Mastung', 'Killa Saifullah', 'Zhob',
    'Loralai', 'Khuzdar', 'Karak', 'Lakki Marwat', 'Bannu', 'Kohat',
    'Dera Ismail Khan', 'Chitral', 'Chakwal', 'Attock', 'Mianwali', 'Bhakkar',
    'Khushab', 'Layyah', 'Jhelum', 'Rawalpindi',
  ],
  'Sorghum': [
    'Jhang', 'Bhakkar', 'Layyah', 'Mianwali', 'Khushab', 'Sargodha', 'Attock',
    'Chakwal', 'Rawalpindi', 'Jhelum', 'Faisalabad', 'Toba Tek Singh',
    'Muzaffargarh', 'Dera Ghazi Khan', 'Rajanpur', 'Dadu', 'Hyderabad',
    'Thatta', 'Badin', 'Tharparkar', 'Sanghar', 'Jamshoro', 'Dera Ismail Khan',
    'Lakki Marwat', 'Bannu', 'Karak', 'Kohat', 'Nasirabad', 'Jaffarabad',
    'Kachhi', 'Sibi', 'Lasbela',
  ],
  'Millet': [
    'Bhakkar', 'Layyah', 'Tharparkar', 'Mianwali', 'Khushab', 'Jhang',
    'Attock', 'Chakwal', 'Rawalpindi', 'Jhelum', 'Rahim Yar Khan', 'Bahawalpur',
    'Bahawalnagar', 'Dera Ghazi Khan', 'Rajanpur', 'Muzaffargarh', 'Sargodha',
    'Umerkot', 'Sanghar', 'Mirpur Khas', 'Dadu', 'Jamshoro', 'Thatta',
    'Dera Ismail Khan', 'Lakki Marwat', 'Karak', 'Bannu', 'Kachhi', 'Sibi',
    'Nasirabad', 'Jhal Magsi', 'Lasbela', 'Kharan',
  ],
  'Gram': [
    'Bhakkar', 'Layyah', 'Khushab', 'Mianwali', 'Jhang', 'Chakwal', 'Attock',
    'Sargodha', 'Muzaffargarh', 'Dera Ghazi Khan', 'Rawalpindi', 'Jhelum',
    'Karak', 'Lakki Marwat', 'Dera Ismail Khan', 'Bannu', 'Kohat', 'Dadu',
    'Larkana', 'Jacobabad', 'Shikarpur', 'Qambar Shahdadkot', 'Thatta',
    'Nasirabad', 'Jaffarabad', 'Kachhi', 'Jhal Magsi', 'Lasbela',
  ],
  'Lentil': [
    'Sialkot', 'Narowal', 'Gujrat', 'Jhelum', 'Chakwal', 'Attock', 'Rawalpindi',
    'Mianwali', 'Bhakkar', 'Khushab', 'Layyah', 'Jhang', 'Dadu', 'Larkana',
    'Jacobabad', 'Shikarpur', 'Thatta', 'Karak', 'Bannu', 'Lakki Marwat',
    'Dera Ismail Khan', 'Nasirabad', 'Jaffarabad',
  ],
  'Mustard': [
    'Bhakkar', 'Layyah', 'Mianwali', 'Khushab', 'Sargodha', 'Jhang',
    'Faisalabad', 'Toba Tek Singh', 'Bahawalpur', 'Bahawalnagar',
    'Rahim Yar Khan', 'Dera Ghazi Khan', 'Rajanpur', 'Muzaffargarh', 'Attock',
    'Chakwal', 'Rawalpindi', 'Okara', 'Kasur', 'Sheikhupura', 'Vehari',
    'Khanewal', 'Multan', 'Lodhran', 'Thatta', 'Badin', 'Hyderabad', 'Sanghar',
    'Mirpur Khas', 'Umerkot', 'Dadu', 'Larkana', 'Khairpur', 'Ghotki',
    'Shikarpur', 'Jacobabad', 'Naushahro Feroze', 'Shaheed Benazirabad',
    'Peshawar', 'Charsadda', 'Mardan', 'Dera Ismail Khan', 'Bannu',
    'Lakki Marwat', 'Kohat', 'Karak', 'Nasirabad', 'Jaffarabad', 'Kachhi',
    'Lasbela',
  ],
  'Potato': [
    'Okara', 'Sahiwal', 'Pakpattan', 'Kasur', 'Sialkot', 'Narowal',
    'Sheikhupura', 'Gujranwala', 'Hafizabad', 'Lahore', 'Nankana Sahib',
    'Jhang', 'Chiniot', 'Sargodha', 'Faisalabad', 'Toba Tek Singh', 'Khanewal',
    'Vehari', 'Swat', 'Dir', 'Chitral', 'Mansehra', 'Abbottabad', 'Peshawar',
    'Mardan', 'Nowshera', 'Malakand', 'Quetta', 'Pishin', 'Killa Saifullah',
    'Kalat', 'Mastung', 'Ziarat',
  ],
  'Chilli': [
    'Umerkot', 'Mirpur Khas', 'Sanghar', 'Tando Allahyar', 'Hyderabad', 'Badin',
    'Tando Muhammad Khan', 'Matiari', 'Thatta', 'Kasur', 'Okara', 'Sahiwal',
    'Vehari', 'Khanewal', 'Multan', 'Muzaffargarh', 'Lodhran', 'Bahawalpur',
    'Bahawalnagar', 'Rahim Yar Khan', 'Lasbela',
  ],
  'Garlic': [
    'Kasur', 'Okara', 'Lahore', 'Sheikhupura', 'Sahiwal', 'Multan', 'Faisalabad',
    'Sialkot', 'Swat', 'Peshawar', 'Mardan', 'Charsadda', 'Kohat', 'Quetta',
    'Pishin', 'Kalat', 'Mastung', 'Loralai', 'Hyderabad', 'Badin', 'Thatta',
  ],
  'Peas': [
    'Okara', 'Sahiwal', 'Sheikhupura', 'Kasur', 'Lahore', 'Gujranwala',
    'Sialkot', 'Narowal', 'Hafizabad', 'Faisalabad', 'Sargodha', 'Pakpattan',
    'Swat', 'Mansehra', 'Abbottabad', 'Peshawar', 'Mardan', 'Charsadda', 'Dir',
    'Quetta', 'Pishin', 'Kalat', 'Mastung', 'Ziarat',
  ],
  'Mango': [
    'Multan', 'Rahim Yar Khan', 'Mirpur Khas', 'Khanewal', 'Muzaffargarh',
    'Bahawalpur', 'Hyderabad', 'Tando Allahyar', 'Vehari', 'Lodhran',
    'Bahawalnagar', 'Dera Ghazi Khan', 'Rajanpur', 'Sahiwal', 'Matiari',
    'Sanghar', 'Umerkot', 'Thatta', 'Naushahro Feroze', 'Khairpur',
    'Shaheed Benazirabad', 'Tando Muhammad Khan', 'Sukkur', 'Ghotki', 'Lasbela',
  ],
  'Apple': [
    'Quetta', 'Pishin', 'Killa Saifullah', 'Kalat', 'Mastung', 'Ziarat', 'Zhob',
    'Loralai', 'Swat', 'Dir', 'Chitral', 'Mansehra', 'Abbottabad',
  ],
  'Banana': [
    'Thatta', 'Sujawal', 'Badin', 'Hyderabad', 'Tando Muhammad Khan', 'Matiari',
    'Tando Allahyar', 'Mirpur Khas', 'Sanghar', 'Shaheed Benazirabad',
    'Naushahro Feroze', 'Khairpur', 'Lasbela', 'Kech',
  ],
  'Kinnow': [
    'Sargodha', 'Toba Tek Singh', 'Mandi Bahauddin', 'Khushab', 'Jhang',
    'Faisalabad', 'Chiniot', 'Hafizabad', 'Sahiwal', 'Okara', 'Vehari',
    'Layyah', 'Bhakkar', 'Mianwali', 'Pakpattan', 'Bahawalnagar',
  ],
  'Orange': [
    'Sargodha', 'Toba Tek Singh', 'Mandi Bahauddin', 'Khushab', 'Jhang',
    'Faisalabad', 'Chiniot', 'Hafizabad', 'Sahiwal', 'Okara', 'Vehari',
    'Layyah', 'Bhakkar', 'Mianwali', 'Pakpattan', 'Bahawalnagar', 'Sialkot',
    'Peshawar', 'Mardan', 'Swat', 'Haripur', 'Swabi', 'Nowshera', 'Charsadda',
  ],
  'Guava': [
    'Kasur', 'Sheikhupura', 'Lahore', 'Sahiwal', 'Okara', 'Pakpattan',
    'Faisalabad', 'Sargodha', 'Gujranwala', 'Chiniot', 'Jhang', 'Larkana',
    'Hyderabad', 'Mirpur Khas', 'Naushahro Feroze', 'Khairpur', 'Sukkur',
    'Shikarpur', 'Matiari', 'Tando Allahyar', 'Kohat', 'Peshawar', 'Nowshera',
    'Bannu', 'Lasbela',
  ],
  'Grapes': [
    'Quetta', 'Pishin', 'Mastung', 'Kalat', 'Killa Saifullah', 'Loralai',
    'Zhob', 'Chakwal', 'Attock', 'Rawalpindi',
  ],
  'Dates': [
    'Khairpur', 'Kech', 'Panjgur', 'Sukkur', 'Dera Ismail Khan',
    'Dera Ghazi Khan', 'Muzaffargarh', 'Jhang', 'Bahawalpur', 'Rahim Yar Khan',
    'Shikarpur', 'Naushahro Feroze', 'Ghotki', 'Gwadar', 'Kharan',
  ],
  'Pomegranate': [
    'Quetta', 'Pishin', 'Kalat', 'Mastung', 'Loralai', 'Killa Saifullah', 'Zhob',
    'Khuzdar', 'Chitral', 'Swat', 'Dir', 'Kohat',
  ],
  'Watermelon': [
    'Bhakkar', 'Layyah', 'Mianwali', 'Khushab', 'Jhang', 'Muzaffargarh',
    'Dera Ghazi Khan', 'Rajanpur', 'Rahim Yar Khan', 'Bahawalpur',
    'Bahawalnagar', 'Khanewal', 'Lodhran', 'Vehari', 'Sargodha', 'Sukkur',
    'Khairpur', 'Ghotki', 'Larkana', 'Dadu', 'Hyderabad', 'Sanghar',
    'Mirpur Khas', 'Thatta', 'Badin', 'Shaheed Benazirabad', 'Naushahro Feroze',
    'Dera Ismail Khan', 'Lakki Marwat', 'Bannu', 'Nasirabad', 'Jaffarabad',
    'Kachhi', 'Sibi', 'Lasbela', 'Kharan',
  ],
};

final _grownSets = {for (final e in _grownIn.entries) e.key: e.value.toSet()};

/// True unless we know [crop] is not grown in [district]. Unknown crops or
/// districts (older listings, free text) are always allowed.
bool isGrownIn(String crop, String district) {
  if (provinceOf(district) == null) return true;
  if (crop == 'Wheat') return !_noWheat.contains(district);
  final set = _grownSets[crop];
  return set == null || set.contains(district);
}

/// Districts to suggest for [crop], main producers first, those in [province]
/// ahead of the rest so the farmer stays close to where they started.
List<String> suggestedDistricts(String crop, {String? province, int limit = 6}) {
  final all = _grownIn[crop] ?? const [];
  final near = [for (final d in all) if (provinceOf(d) == province) d];
  return [...near, ...all.where((d) => !near.contains(d))].take(limit).toList();
}
