import 'package:flutter/material.dart';
import 'package:kids_wholesale/data/app_store.dart';

Future<bool> requireSignIn(BuildContext context) async {
  if (AppScope.of(context).isSignedIn) return true;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Please sign in from the Profile tab.')),
    );
  return false;
}
