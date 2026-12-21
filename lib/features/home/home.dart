import 'package:flutter/material.dart';
import 'package:notes/core/network/api_exception.dart';
import 'package:notes/core/network/client.dart';
import 'package:notes/features/home/data/product.dart';
import 'package:notes/features/home/data/product_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.repository});

  /// Inject a fake repository in tests; defaults to the shared client.
  final ProductRepository? repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ProductRepository _repository =
      widget.repository ?? ProductRepository(DioClient.instance.dio);
  late Future<List<Product>> _products;

  @override
  void initState() {
    super.initState();
    _products = _repository.getProducts(); // fetched once, not on every build
  }

  void _retry() {
    setState(() => _products = _repository.getProducts());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      body: FutureBuilder<List<Product>>(
        future: _products,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message =
                error is ApiException ? error.message : 'Something went wrong.';
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _retry, child: const Text('Retry')),
                ],
              ),
            );
          }
          final products = snapshot.data ?? const [];
          if (products.isEmpty) {
            return const Center(child: Text('No products found.'));
          }
          return ListView.separated(
            itemCount: products.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final p = products[index];
              return ListTile(
                contentPadding: EdgeInsets.all(30),
                leading: Image.network(p.image, width: 48, height: 48),
                title: Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Text('\$${p.price.toStringAsFixed(2)}'),
              );
            },
          );
        },
      ),
    );
  }
}
