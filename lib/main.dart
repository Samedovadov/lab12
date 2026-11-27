import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void main() {
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit()),
        BlocProvider(create: (_) => CartBloc()),
      ],
      child: const ShoppingApp(),
    ),
  );
}

class ShoppingApp extends StatelessWidget {
  const ShoppingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Narxoz Shop',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthSuccess extends AuthState {
  const AuthSuccess(this.username, this.email);

  final String username;
  final String email;

  @override
  List<Object?> get props => [username, email];
}

class AuthError extends AuthState {
  const AuthError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(const AuthInitial());

  Future<void> login(String email, String password) async {
    if (state is AuthLoading) return;

    emit(const AuthLoading());
    await Future<void>.delayed(const Duration(milliseconds: 900));

    if (isClosed) return;

    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail == 'student@narxoz.kz' && password == '123456') {
      emit(AuthSuccess('Student', normalizedEmail));
    } else {
      emit(const AuthError('Incorrect email or password.'));
    }
  }
}

class Product extends Equatable {
  const Product(this.id, this.name, this.price);

  final int id;
  final String name;
  final int price;

  @override
  List<Object?> get props => [id, name, price];
}

class CartItem extends Equatable {
  const CartItem(this.product, this.quantity);

  final Product product;
  final int quantity;

  int get subtotal => product.price * quantity;

  @override
  List<Object?> get props => [product, quantity];
}

abstract class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => const [];
}

class AddProductEvent extends CartEvent {
  const AddProductEvent(this.product);

  final Product product;

  @override
  List<Object?> get props => [product];
}

class RemoveProductEvent extends CartEvent {
  const RemoveProductEvent(this.productId);

  final int productId;

  @override
  List<Object?> get props => [productId];
}

class ClearCartEvent extends CartEvent {
  const ClearCartEvent();
}

class CartState extends Equatable {
  CartState(Iterable<CartItem> items)
    : items = List<CartItem>.unmodifiable(items);

  final List<CartItem> items;

  int get totalPrice => items.fold(0, (total, item) => total + item.subtotal);
  int get count => items.fold(0, (total, item) => total + item.quantity);

  @override
  List<Object?> get props => [items];
}

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc() : super(CartState(const [])) {
    on<AddProductEvent>(_onAdd);
    on<RemoveProductEvent>(_onRemove);
    on<ClearCartEvent>((event, emit) => emit(CartState(const [])));
  }

  void _onAdd(AddProductEvent event, Emitter<CartState> emit) {
    final items = state.items.toList();
    final index = items.indexWhere(
      (item) => item.product.id == event.product.id,
    );

    if (index == -1) {
      items.add(CartItem(event.product, 1));
    } else {
      final item = items[index];
      items[index] = CartItem(item.product, item.quantity + 1);
    }

    emit(CartState(items));
  }

  void _onRemove(RemoveProductEvent event, Emitter<CartState> emit) {
    final items = state.items.toList();
    final index = items.indexWhere(
      (item) => item.product.id == event.productId,
    );
    if (index == -1) return;

    final item = items[index];
    if (item.quantity == 1) {
      items.removeAt(index);
    } else {
      items[index] = CartItem(item.product, item.quantity - 1);
    }

    emit(CartState(items));
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: BlocConsumer<AuthCubit, AuthState>(
                listener: (context, state) {
                  if (state is AuthError) {
                    final messenger = ScaffoldMessenger.of(context);
                    messenger.removeCurrentSnackBar();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        backgroundColor: Colors.red.shade800,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }

                  if (state is AuthSuccess) {
                    ScaffoldMessenger.of(context).clearSnackBars();
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => CatalogScreen(username: state.username),
                      ),
                    );
                  }
                },
                builder: (context, state) {
                  final isLoading = state is AuthLoading;

                  return Form(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Narxoz Shop',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _emailController,
                          enabled: !isLoading,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          enabled: !isLoading,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Password',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (isLoading)
                          const Center(child: CircularProgressIndicator())
                        else
                          FilledButton(
                            onPressed: () {
                              FocusScope.of(context).unfocus();
                              context.read<AuthCubit>().login(
                                _emailController.text,
                                _passwordController.text,
                              );
                            },
                            child: const Text('Log in'),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key, required this.username});

  final String username;

  static const _products = [
    Product(1, 'Notebook', 1500),
    Product(2, 'Water Bottle', 3500),
    Product(3, 'Backpack', 12000),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catalog'),
        actions: [
          BlocBuilder<CartBloc, CartState>(
            builder: (context, state) {
              return IconButton(
                tooltip: 'Open cart (${state.count})',
                icon: Badge(
                  label: Text('${state.count}'),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const CartScreen()),
                  );
                },
              );
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Welcome, $username',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          for (final product in _products)
            Card(
              child: ListTile(
                title: Text(product.name),
                subtitle: Text('${product.price} ₸'),
                trailing: FilledButton.tonal(
                  onPressed: () {
                    context.read<CartBloc>().add(AddProductEvent(product));
                  },
                  child: const Text('Add'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shopping Cart')),
      body: BlocBuilder<CartBloc, CartState>(
        builder: (context, state) {
          return Column(
            children: [
              Expanded(
                child: state.items.isEmpty
                    ? const Center(child: Text('Your cart is empty.'))
                    : ListView.builder(
                        itemCount: state.items.length,
                        itemBuilder: (context, index) {
                          final item = state.items[index];

                          return ListTile(
                            title: Text(item.product.name),
                            subtitle: Text(
                              '${item.quantity} × ${item.product.price} ₸',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('${item.subtotal} ₸'),
                                IconButton(
                                  tooltip: 'Remove one ${item.product.name}',
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () {
                                    context.read<CartBloc>().add(
                                      RemoveProductEvent(item.product.id),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              SafeArea(
                top: false,
                minimum: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total: ${state.totalPrice} ₸',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    OutlinedButton(
                      onPressed: state.items.isEmpty
                          ? null
                          : () {
                              context.read<CartBloc>().add(
                                const ClearCartEvent(),
                              );
                            },
                      child: const Text('Clear All'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
