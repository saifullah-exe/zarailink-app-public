import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/farm_plot.dart';
import '../../auth/repositories/user_repository.dart';
import '../../crop/providers/crop_providers.dart' show farmPlotsProvider;

/// The farmer's plots with their active crop and latest soil test. Unlike
/// [farmPlotsProvider] (crop form, quiet on errors) this one reports errors
/// so the soil tab can say why it is empty.
final plotsProvider = FutureProvider.autoDispose<List<FarmPlot>>((ref) => UserRepository.instance.farmPlots());

/// Reloads every list of plots after one was added, edited or deleted.
void refreshPlots(void Function(ProviderOrFamily) invalidate) {
  invalidate(plotsProvider);
  invalidate(farmPlotsProvider);
}

/// The plot the soil tab shows (null = the first one).
final selectedPlotIdProvider = StateProvider<String?>((_) => null);
