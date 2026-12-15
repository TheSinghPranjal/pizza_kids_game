import 'recipe.dart';

enum Customer {
  panda('Piko', {Topping.mushroom, Topping.spinach}),
  bunny('Bella', {Topping.basil, Topping.tomato}),
  bear('Milo', {Topping.sausage, Topping.corn}),
  cat('Coco', {Topping.chicken, Topping.olive}),
  dog('Ollie', {Topping.pepperoni, Topping.sausage}),
  turtle('Tutu', {Topping.capsicum, Topping.spinach}),
  fox('Ruby', {Topping.cherryTomato, Topping.jalapeno}),
  lion('Leo', {Topping.pepperoni, Topping.chicken}),
  penguin('Kiki', {Topping.pineapple, Topping.onion}),
  mouse('Nino', {Topping.cheeseSlice, Topping.corn});

  const Customer(this.title, this.likes);
  final String title;
  final Set<Topping> likes;
}
