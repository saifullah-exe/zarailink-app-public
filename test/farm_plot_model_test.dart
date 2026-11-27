import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/models/farm_plot.dart';

void main() {
  test('parses Decimal fields sent as strings', () {
    final p = FarmPlot.fromJson({
      'id': 'a1', 'farmer_id': 'f1', 'plot_name': 'North field',
      'area_acres': '2.50', 'soil_type': 'Loam', 'gps_lat': '31.52040', 'gps_lng': '74.35870',
      'created_at': '2026-11-16T09:00:00Z',
    });
    expect(p.areaAcres, 2.5);
    expect(p.gpsLat, closeTo(31.5204, 1e-9));
    expect(p.gpsLng, closeTo(74.3587, 1e-9));
  });

  test('unwraps a {"data": ...} body and accepts numbers', () {
    final p = FarmPlot.fromJson({
      'data': {'id': 7, 'farmer_id': 'f1', 'plot_name': 'B', 'area_acres': 3, 'gps_lat': 30.1, 'gps_lng': 71.4, 'created_at': 'x'},
    });
    expect(p.id, '7');
    expect(p.plotName, 'B');
    expect(p.areaAcres, 3.0);
  });
}
