import 'package:flutter/material.dart';
import 'package:kids_wholesale/data/app_store.dart';
import 'package:kids_wholesale/utils/auth_gate.dart';
import 'package:kids_wholesale/utils/money.dart';
import 'package:kids_wholesale/widgets/added_to_cart_sheet.dart';
import 'package:kids_wholesale/api/api_config.dart';
import 'package:kids_wholesale/constants/colors.dart';
import 'package:kids_wholesale/models/product.dart';
import 'package:kids_wholesale/api/shop_api.dart';

class ProductDetailsScreen extends StatefulWidget {
  final Product product;
  final ValueChanged<Product> onAdd;
  final VoidCallback? onViewCart;

  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.onAdd,
    this.onViewCart,
  });

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late Product _product;
  Product get product => _product;
  int _quantity = 1;
  bool _saving = false;

  Future<void> _addToCart() async {
    if (_saving) return;
    final store = AppScope.maybeOf(context);
    if (store == null) {
      for (var i = 0; i < _quantity; i++) {
        widget.onAdd(product);
      }
      return;
    }
    setState(() => _saving = true);
    try {
      if (!await requireSignIn(context) || !mounted) return;
      final quantity = _quantity;
      final added = await saveAction(
        context,
        () => store.addToCart(product, quantity: quantity),
      );
      if (added && mounted) {
        await showAddedToCartSheet(
          context,
          product: product,
          quantity: quantity,
          onViewCart: widget.onViewCart,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _loadProductDetails();
  }

  Future<void> _loadProductDetails() async {
    final id = int.tryParse(widget.product.id);
    if (id == null) return;
    try {
      final response = await ShopApi().product(id);
      final data = Map<String, dynamic>.from((response as Map)['data'] as Map);
      final images = Product.imageUrlsFromJson(data);
      if (!mounted) return;
      setState(() {
        _product = Product(
          data['name']?.toString() ?? widget.product.title,
          data['category_name']?.toString() ?? widget.product.age,
          double.tryParse(data['price'].toString()) ?? widget.product.price,
          widget.product.icon,
          widget.product.color,
          id: widget.product.id,
          categoryId: widget.product.categoryId,
          description:
              data['description']?.toString() ?? widget.product.description,
          imageUrl: data['image_url']?.toString() ?? widget.product.imageUrl,
          imageUrls: images.isEmpty ? widget.product.images : images,
        );
      });
    } catch (_) {
      // Keep the supplied description if the detail request fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _ProductImageCarousel(product: product),
          const SizedBox(height: 20),
          const Text(
            'Description',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            product.description.trim().isNotEmpty
                ? product.description
                : 'No description available.',
            style: const TextStyle(color: muted, height: 1.55),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: blue.withValues(alpha: .14)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'QTY',
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Decrease quantity',
                        onPressed: !_saving && _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      SizedBox(
                        width: 42,
                        child: Text(
                          '$_quantity',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Increase quantity',
                        onPressed: !_saving && _quantity < 99
                            ? () => setState(() => _quantity++)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Text(
                    'Total: ${formatMmk(product.price * _quantity)}',
                    style: const TextStyle(
                      color: blue,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _addToCart,
                child: Text(_saving ? 'Saving...' : 'Add to Cart'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductImageCarousel extends StatefulWidget {
  const _ProductImageCarousel({required this.product});
  final Product product;

  @override
  State<_ProductImageCarousel> createState() => _ProductImageCarouselState();
}

class _ProductImageCarouselState extends State<_ProductImageCarousel> {
  final _controller = PageController();
  int _page = 0;
  static const _demoImages = [
    'assets/products/books.png',
    'assets/products/toys.png',
    'assets/products/flashcards.png',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.product.images.isEmpty
        ? _demoImages
        : widget.product.images;
    return SizedBox(
      height: 270,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: ColoredBox(
          color: widget.product.color,
          child: Stack(
            children: [
              PageView.builder(
                controller: _controller,
                itemCount: images.length,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, index) {
                  final image = images[index];
                  if (image.startsWith('assets/')) {
                    return Image.asset(image, fit: BoxFit.contain);
                  }
                  return Image.network(
                    Uri.parse(ApiConfig.shopBaseUrl).resolve(image).toString(),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Center(
                      child: Icon(widget.product.icon, size: 72, color: blue),
                    ),
                  );
                },
              ),
              if (images.length > 1) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton.filledTonal(
                    tooltip: 'Previous image',
                    onPressed: _page == 0
                        ? null
                        : () => _controller.previousPage(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                          ),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton.filledTonal(
                    tooltip: 'Next image',
                    onPressed: _page >= images.length - 1
                        ? null
                        : () => _controller.nextPage(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                          ),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
                Positioned(
                  bottom: 12,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var index = 0; index < images.length; index++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _page == index ? 18 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _page == index ? blue : Colors.white70,
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
