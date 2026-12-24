import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/customer_catalog_repository.dart';
import '../../../../shared/models/customer_models.dart';

final activeBannersProvider = FutureProvider<List<CustomerBanner>>((ref) async {
  final repo = ref.watch(customerCatalogRepositoryProvider);
  return repo.getActiveBanners();
});

final categoryTreeProvider = FutureProvider<List<CustomerCategory>>((ref) async {
  final repo = ref.watch(customerCatalogRepositoryProvider);
  final categories = await repo.getCategoryTree();
  return categories.where((c) => c.active).toList();
});

final featuredProductsProvider = FutureProvider<List<CustomerProduct>>((ref) async {
  final repo = ref.watch(customerCatalogRepositoryProvider);
  return repo.getProducts(size: 8, sort: 'createdAt,desc');
});

final newArrivalsProvider = FutureProvider<List<CustomerProduct>>((ref) async {
  final repo = ref.watch(customerCatalogRepositoryProvider);
  return repo.getProducts(size: 8, sort: 'id,desc');
});

final homeTraceabilityPassportProvider =
    FutureProvider<CustomerCottonLotPassport?>((ref) async {
      final repo = ref.watch(customerCatalogRepositoryProvider);
      try {
        return await repo.getTraceabilityPassport();
      } catch (_) {
        return null;
      }
    });
