import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/cupertino.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';

import 'package:piggy_flutter/blocs/categories/categories.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/category_repository.dart';

class CategoriesBloc extends Bloc<CategoriesEvent, CategoriesState> {
  CategoriesBloc({required this.categoryRepository, required this.authBloc})
    : assert(categoryRepository != null),
      assert(authBloc != null),
      super(CategoriesLoading()) {
    on<CategoriesEvent>((event, emit) async {
      if (event is CategoriesLoad) {
        await _mapLoadCategoriesToState(emit);
      } else if (event is CategorySave) {
        emit(CategoriesLoading());
        try {
          await categoryRepository.createOrUpdateCategory(event.category);
          emit(CategorySaved());
          add(CategoriesLoad());
        } catch (error) {
          emit(CategorySaveFailure(errorMessage: error.toString()));
        }
      }
    }, transformer: sequential());

    authBlocSubscription = authBloc.stream.listen((AuthState state) {
      if (state is AuthAuthenticated) {
        add(CategoriesLoad());
      }
    });
  }

  final CategoryRepository categoryRepository;
  final AuthBloc authBloc;

  late StreamSubscription<AuthState> authBlocSubscription;

  Future<void> _mapLoadCategoriesToState(Emitter<CategoriesState> emit) async {
    try {
      final List<Category> categories = await categoryRepository
          .getTenantCategories();
      emit(CategoriesLoaded(categories));
    } catch (e) {
      CategoriesNotLoaded();
    }
  }

  @override
  Future<void> close() {
    authBlocSubscription.cancel();
    return super.close();
  }
}
