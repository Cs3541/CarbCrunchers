import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:carb_cruncher/models/category_model.dart';
import 'package:carb_cruncher/models/recipe_model.dart';
import 'package:carb_cruncher/views/recipe_page.dart';
import 'package:carb_cruncher/widgets/browse/recommend_recipe_dialog.dart';
import 'package:carb_cruncher/widgets/browse/recipe_search_delegate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:carb_cruncher/models/recipe_recommendation_store.dart';

import '../widgets/browse/category_section.dart';

class AppState {
  static final ValueNotifier<bool> canAddToUserRecipes = ValueNotifier<bool>(
    false,
  );
}

enum BrowseRecipiesState { loading, loaded, error }

class BrowseRecipiesScreen extends StatefulWidget {
  const BrowseRecipiesScreen({super.key});

  @override
  State<BrowseRecipiesScreen> createState() => _BrowseRecipiesState();
}

class _BrowseRecipiesState extends State<BrowseRecipiesScreen> {
  BrowseRecipiesState _state = BrowseRecipiesState.loading;

  final Map<RecipeCategory, List<Recipe>> _recipes = {};
  final Map<RecipeCategory, DocumentSnapshot?> _lastDoc = {};
  final Set<RecipeCategory> _loading = {};
  final Set<RecipeCategory> _done = {};
  final _recommendationStore = RecipeRecommendationStore();

  Future<void> _recommendRecipe(Recipe recipe) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to recommend recipes.')),
      );
      return;
    }

    final friend = await showDialog<RecommendationFriend>(
      context: context,
      builder: (_) => RecommendRecipeDialog(userId: user.uid),
    );
    if (friend == null || !mounted) return;

    try {
      await _recommendationStore.sendToFriend(
        recipientUid: friend.uid,
        recipe: recipe,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Recipe recommended to ${friend.username}.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not recommend recipe: $error')),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _initialLoad();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _initialLoad() async {
    await Future.wait(recipeCategories.map(_loadMore));
    if (!mounted) return;
    setState(() => _state = BrowseRecipiesState.loaded);
  }

  Future<void> _loadMore(RecipeCategory category) async {
    if (_loading.contains(category) || _done.contains(category)) return;
    setState(() => _loading.add(category));

    try {
      final result = await Recipe.fetchRecipesByCategory(
        category,
        after: _lastDoc[category],
      );
      final recipes = result['recipes'] as List<Recipe>;

      if (!mounted) return;
      setState(() {
        _recipes.putIfAbsent(category, () => []).addAll(recipes);
        _lastDoc[category] = result['lastDoc'] as DocumentSnapshot?;
        if (recipes.length < 20) _done.add(category);
        _loading.remove(category);
      });
    } catch (e) {
      debugPrint('Error loading ${category.name}: $e');
    } finally {
      if (mounted) setState(() => _loading.remove(category));
    }
  }

  @override
  Widget build(BuildContext context) {
    // app bar with title "My Recipes" and a back button
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 247, 231, 206),
      appBar: AppBar(
        title: Text(
          'Browse Recipes',
          style: const TextStyle(
            fontSize: 28.0,
            fontWeight: FontWeight.bold,
            fontFamily: 'Homemade Apple',
            color: Color(0xFFB45309),
          ),
        ),
        backgroundColor: const Color.fromARGB(255, 247, 231, 206),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () async {
              final navigator = Navigator.of(context);
              final recipe = await showSearch<Recipe?>(
                context: context,
                delegate: RecipeSearchDelegate(),
              );
              if (recipe != null && mounted) {
                navigator.push(
                  MaterialPageRoute(builder: (_) => RecipePage(recipe: recipe)),
                );
              }
            },
          ),
        ],
      ),
      body: _state == BrowseRecipiesState.loading
          ? const Center(child: CircularProgressIndicator())
          : _state == BrowseRecipiesState.error
          ? const Center(child: Text('Failed to load recipes.'))
          : ListView(
              children: [
                for (final category in recipeCategories)
                  RecipeCategorySection(
                    category: category,
                    recipies: _recipes[category] ?? [],
                    isLoading: false,
                    onLoadMore: () => _loadMore(category),
                    onRecommend: _recommendRecipe,
                  ),
              ],
            ),
    );
  }
}
