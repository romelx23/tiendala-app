import 'package:intl/intl.dart';
import '../data/local/local_database.dart';

class AnalyticsService {
  final LocalDatabase _localDatabase;

  AnalyticsService({required LocalDatabase localDatabase})
      : _localDatabase = localDatabase;

  /// Get sales analytics for a specific date range
  Future<SalesAnalytics> getSalesAnalytics({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final proformas = await _localDatabase.getAllProformas();

    // Filter by date range
    final filteredProformas = proformas.where((p) {
      final pDate = DateTime.parse(p.date);
      return pDate.isAfter(startDate) && pDate.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();

    final totalRevenue = filteredProformas.fold<double>(
      0,
      (sum, p) => sum + p.total,
    );

    final totalProformas = filteredProformas.length;
    final averageSaleValue = totalProformas > 0 ? totalRevenue / totalProformas : 0.0;

    return SalesAnalytics(
      startDate: startDate,
      endDate: endDate,
      totalRevenue: totalRevenue,
      totalProformas: totalProformas,
      averageSaleValue: averageSaleValue,
    );
  }

  /// Get top selling products
  Future<List<ProductSalesData>> getTopSellingProducts({int limit = 10}) async {
    final proformas = await _localDatabase.getAllProformas();
    final products = await _localDatabase.getAllProducts();

    // Count items sold
    final itemSales = <String, int>{};
    final itemNames = <String, String>{};

    for (final proforma in proformas) {
      for (final item in proforma.items) {
          itemSales[item.productId] = (itemSales[item.productId] ?? 0) + item.qty;
          // Find product name
          final product = products.firstWhere(
            (p) => p.productId == item.productId,
            orElse: () => products.first,
          );
          itemNames[item.productId] = product.name;
        }
      }

    // Sort and limit
    final sorted = itemSales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(limit).map((entry) {
      return ProductSalesData(
        productId: entry.key,
        productName: itemNames[entry.key] ?? 'Desconocido',
        quantitySold: entry.value,
      );
    }).toList();
  }

  /// Get daily sales summary
  Future<List<DailySalesData>> getDailySalesSummary({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final proformas = await _localDatabase.getAllProformas();

    // Group by date
    final salesByDate = <String, double>{};
    final countByDate = <String, int>{};

    for (final proforma in proformas) {
      final pDate = DateTime.parse(proforma.date);
      if (pDate.isAfter(startDate) && pDate.isBefore(endDate.add(const Duration(days: 1)))) {
        final dateKey = DateFormat('yyyy-MM-dd').format(pDate);
        salesByDate[dateKey] = (salesByDate[dateKey] ?? 0) + proforma.total;
        countByDate[dateKey] = (countByDate[dateKey] ?? 0) + 1;
      }
    }

    // Convert to list and sort
    final result = salesByDate.entries.map((entry) {
      return DailySalesData(
        date: DateTime.parse(entry.key),
        totalSales: entry.value,
        numberOfTransactions: countByDate[entry.key] ?? 0,
      );
    }).toList();

    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  /// Get sales by category
  Future<List<CategorySalesData>> getSalesByCategory({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final proformas = await _localDatabase.getAllProformas();
    final products = await _localDatabase.getAllProducts();

    // Create a category map
    final categoryMap = <String, String>{};
    for (final product in products) {
      categoryMap[product.productId] = product.category;
    }

    // Group sales by category
    final salesByCategory = <String, double>{};
    final countByCategory = <String, int>{};

    for (final proforma in proformas) {
      final pDate = DateTime.parse(proforma.date);
      if (pDate.isAfter(startDate) && pDate.isBefore(endDate.add(const Duration(days: 1)))) {
        for (final item in proforma.items) {
            final category = categoryMap[item.productId] ?? 'Otros';
            final itemTotal = item.price * item.qty;
            salesByCategory[category] = (salesByCategory[category] ?? 0) + itemTotal;
            countByCategory[category] = (countByCategory[category] ?? 0) + 1;
        }
      }
    }

    return salesByCategory.entries.map((entry) {
      return CategorySalesData(
        category: entry.key,
        totalSales: entry.value,
        itemsCount: countByCategory[entry.key] ?? 0,
      );
    }).toList();
  }
}

class SalesAnalytics {
  final DateTime startDate;
  final DateTime endDate;
  final double totalRevenue;
  final int totalProformas;
  final double averageSaleValue;

  SalesAnalytics({
    required this.startDate,
    required this.endDate,
    required this.totalRevenue,
    required this.totalProformas,
    required this.averageSaleValue,
  });
}

class ProductSalesData {
  final String productId;
  final String productName;
  final int quantitySold;

  ProductSalesData({
    required this.productId,
    required this.productName,
    required this.quantitySold,
  });
}

class DailySalesData {
  final DateTime date;
  final double totalSales;
  final int numberOfTransactions;

  DailySalesData({
    required this.date,
    required this.totalSales,
    required this.numberOfTransactions,
  });
}

class CategorySalesData {
  final String category;
  final double totalSales;
  final int itemsCount;

  CategorySalesData({
    required this.category,
    required this.totalSales,
    required this.itemsCount,
  });
}
