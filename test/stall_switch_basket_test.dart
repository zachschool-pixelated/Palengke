import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:palengkego/controllers/order_controller.dart';
import 'package:palengkego/controllers/stall_board_controller.dart';
import 'package:palengkego/services/local_cache_service.dart';
import 'package:palengkego/services/market_repository.dart';
import 'package:palengkego/services/psgc_api_service.dart';
import 'package:palengkego/views/buyer/stall_detail_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'StallDetailView asks before replacing items from another stall',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repository = InMemoryMarketRepository();
      final stalls = await repository.getStalls();
      final stallA = stalls[0];
      final stallB = stalls[1];
      final productsA = await repository.getProductsForStall(stallA.id);
      final orderController = OrderController(
        repository: repository,
        cacheService: LocalCacheService(),
      )..addToCart(stallA, productsA.first);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => StallBoardController(
                repository: repository,
                psgcApiService: PsgcApiService(),
                cacheService: LocalCacheService(),
              ),
            ),
            ChangeNotifierProvider.value(value: orderController),
          ],
          child: MaterialApp(home: StallDetailView(stall: stallB)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pre-Order').first);
      await tester.pumpAndSettle();

      expect(find.text('Start a new basket?'), findsOneWidget);
      await tester.tap(find.text('Keep Current'));
      await tester.pumpAndSettle();
      expect(orderController.activeStall?.id, stallA.id);
      expect(orderController.totalItemCount, 1);

      await tester.tap(find.text('Pre-Order').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace Basket'));
      await tester.pumpAndSettle();
      expect(orderController.activeStall?.id, stallB.id);
      expect(orderController.totalItemCount, 1);
    },
  );
}
