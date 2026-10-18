import 'package:latlong2/latlong.dart';

/// District centres for the demand map (SDS FR6.2, FR7.3). The API sends
/// only district names; geometry is the app's job. Punjab and Sindh in full,
/// plus the other districts the profile form offers.
const _coords = <String, (double, double)>{
  // Punjab
  'lahore': (31.5204, 74.3587),
  'faisalabad': (31.4504, 73.1350),
  'rawalpindi': (33.5651, 73.0169),
  'multan': (30.1575, 71.5249),
  'gujranwala': (32.1877, 74.1945),
  'sialkot': (32.4945, 74.5229),
  'sargodha': (32.0836, 72.6711),
  'bahawalpur': (29.3956, 71.6836),
  'sheikhupura': (31.7167, 73.9850),
  'jhang': (31.2681, 72.3181),
  'rahimyarkhan': (28.4202, 70.2952),
  'gujrat': (32.5731, 74.1005),
  'kasur': (31.1187, 74.4507),
  'sahiwal': (30.6682, 73.1114),
  'okara': (30.8138, 73.4534),
  'deraghazikhan': (30.0459, 70.6403),
  'muzaffargarh': (30.0736, 71.1805),
  'khanewal': (30.3017, 71.9321),
  'vehari': (30.0445, 72.3556),
  'pakpattan': (30.3436, 73.3870),
  'bahawalnagar': (29.9987, 73.2536),
  'tobateksingh': (30.9709, 72.4827),
  'mandibahauddin': (32.5861, 73.4917),
  'hafizabad': (32.0709, 73.6880),
  'narowal': (32.1020, 74.8730),
  'chiniot': (31.7200, 72.9789),
  'jhelum': (32.9425, 73.7257),
  'chakwal': (32.9328, 72.8630),
  'attock': (33.7660, 72.3609),
  'mianwali': (32.5839, 71.5370),
  'khushab': (32.2967, 72.3525),
  'bhakkar': (31.6253, 71.0657),
  'layyah': (30.9693, 70.9428),
  'rajanpur': (29.1044, 70.3301),
  'lodhran': (29.5339, 71.6324),
  'nankanasahib': (31.4500, 73.7069),
  'islamabad': (33.6844, 73.0479),
  // Sindh
  'karachi': (24.8607, 67.0011),
  'hyderabad': (25.3960, 68.3578),
  'sukkur': (27.7052, 68.8574),
  'larkana': (27.5570, 68.2264),
  'nawabshah': (26.2442, 68.4100),
  'mirpurkhas': (25.5276, 69.0111),
  'jacobabad': (28.2769, 68.4514),
  'shikarpur': (27.9556, 68.6382),
  'khairpur': (27.5295, 68.7592),
  'dadu': (26.7319, 67.7750),
  'thatta': (24.7461, 67.9235),
  'badin': (24.6560, 68.8370),
  'sanghar': (26.0464, 68.9481),
  'ghotki': (28.0060, 69.3150),
  'umerkot': (25.3615, 69.7361),
  'naushahroferoze': (26.8401, 68.1227),
  'tandoallahyar': (25.4605, 68.7194),
  'matiari': (25.5971, 68.4467),
  'jamshoro': (25.4304, 68.2809),
  // Elsewhere (profile form districts)
  'peshawar': (34.0151, 71.5249),
  'mardan': (34.1986, 72.0404),
  'swat': (34.7717, 72.3600),
  'quetta': (30.1798, 66.9750),
  'gwadar': (25.1264, 62.3225),
  'muzaffarabad': (34.3700, 73.4711),
  'mirpur': (33.1484, 73.7510),
  'gilgit': (35.9208, 74.3080),
  'skardu': (35.2971, 75.6333),
};

/// Other spellings (AMIS and people abbreviate long names).
const _aliases = {
  'dgkhan': 'deraghazikhan',
  'ryk': 'rahimyarkhan',
  'rykhan': 'rahimyarkhan',
  'ttsingh': 'tobateksingh',
  'mbdin': 'mandibahauddin',
  'mandibahaudin': 'mandibahauddin',
  'shaheedbenazirabad': 'nawabshah',
  'benazirabad': 'nawabshah',
  'mirpurkhaas': 'mirpurkhas',
  'nowshehroferoze': 'naushahroferoze',
  'mingora': 'swat',
  'nankana': 'nankanasahib',
  'sheikupura': 'sheikhupura',
};

String _key(String district) => district.toLowerCase().replaceAll(RegExp('[^a-z]'), '');

/// Where to draw [district] on the map, or null when we don't know it
/// (and for the merged "Other").
LatLng? districtLatLng(String district) {
  var k = _key(district);
  k = _aliases[k] ?? k;
  final c = _coords[k];
  return c == null ? null : LatLng(c.$1, c.$2);
}

/// Centre of Punjab + Sindh, where the map opens.
const punjabSindhCentre = LatLng(28.9, 70.6);
