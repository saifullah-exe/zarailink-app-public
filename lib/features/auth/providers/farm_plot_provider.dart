import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zarailink_app/core/models/farm_plot.dart';
import 'package:zarailink_app/features/auth/repositories/user_repository.dart';

// ============================================================
// Farm Plot State
// ============================================================

class FarmPlotState {
  final bool isLoading;
  final String? error;

  /// True after createPlot() completes — triggers snackbar + pop
  final bool isSuccess;

  /// Locally accumulated list of plots registered this session
  final List<FarmPlot> plots;

  const FarmPlotState({
    this.isLoading = false,
    this.error,
    this.isSuccess = false,
    this.plots = const [],
  });

  FarmPlotState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool? isSuccess,
    List<FarmPlot>? plots,
  }) {
    return FarmPlotState(
      isLoading: isLoading ?? this.isLoading,
      error:     clearError ? null : (error ?? this.error),
      isSuccess: isSuccess  ?? this.isSuccess,
      plots:     plots      ?? this.plots,
    );
  }
}

// ============================================================
// Farm Plot Notifier
// ============================================================

class FarmPlotNotifier extends Notifier<FarmPlotState> {
  @override
  FarmPlotState build() => const FarmPlotState();

  Future<void> createPlot({
    required String plotName,
    double? areaAcres,
    String? soilType,
    double? gpsLat,
    double? gpsLng,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, isSuccess: false);
    try {
      // ── MOCK (comment out to re-enable real API) ────────────
      await Future.delayed(const Duration(milliseconds: 800));
      final plot = FarmPlot(
        id: 'mock-${state.plots.length + 1}',
        farmerId: 'mock-farmer',
        plotName: plotName,
        areaAcres: areaAcres,
        soilType: soilType,
        gpsLat: gpsLat,
        gpsLng: gpsLng,
        createdAt: DateTime.now().toIso8601String(),
      );
      // final plot = await UserRepository.instance.createFarmPlot(
      //   plotName:  plotName,
      //   areaAcres: areaAcres,
      //   soilType:  soilType,
      //   gpsLat:    gpsLat,
      //   gpsLng:    gpsLng,
      // );
      // ────────────────────────────────────────────────────────
      state = state.copyWith(
        isLoading: false,
        isSuccess: true,
        plots: [...state.plots, plot],
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

  void resetSuccess() => state = state.copyWith(isSuccess: false);
  void clearError()   => state = state.copyWith(clearError: true);

  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('409')) return 'You have reached the maximum of 10 plots.';
    final match = RegExp(r'ApiException\(\d+\): (.+)').firstMatch(msg);
    return match?.group(1) ?? msg;
  }
}

// ============================================================
// Provider
// ============================================================

final farmPlotProvider = NotifierProvider<FarmPlotNotifier, FarmPlotState>(
  FarmPlotNotifier.new,
);
