import 'package:flutter/material.dart';

class AuthRouteObserver extends NavigatorObserver {
  final ValueNotifier<bool> isAuthRoute = ValueNotifier<bool>(false);

  void _update(Route<dynamic>? route) {
    isAuthRoute.value = route?.settings.name?.startsWith('/auth') ?? false;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _update(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _update(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _update(newRoute);
  }
}

final AuthRouteObserver authRouteObserver = AuthRouteObserver();
