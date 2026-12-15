import 'app_controller.dart';
import '../models/order_record.dart';

class MainUserController {
  Future<OrderRecord?> checkout(AppController state) => state.checkoutBag();
}
