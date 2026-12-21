import 'package:dio/dio.dart';
import 'package:notes/core/network/api_exception.dart';
import 'package:notes/features/home/data/product.dart';

class ProductRepository {
  ProductRepository(this._dio);

  final Dio _dio;

  Future<List<Product>> getProducts() async {
    try {
      final response = await _dio.get<List<dynamic>>('/products');
      final data = response.data ?? const [];
      return data
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
