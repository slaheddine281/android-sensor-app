package com.example.ecofood.data

data class FridgeItem(
    val name: String,
    val calories: Int,
    val quantity: Int = 1
)

data class Meal(
    val name: String,
    val ingredients: List<String>,
    val calories: Int,
    val steps: String
)

object SampleData {
    val fridge = listOf(
        FridgeItem("Eggs", 78, 4),
        FridgeItem("Tomato", 22, 2),
        FridgeItem("Spinach", 23, 1),
        FridgeItem("Chicken breast", 165, 1),
        FridgeItem("Rice", 206, 1),
        FridgeItem("Yogurt", 100, 2),
        FridgeItem("Banana", 105, 2)
    )

    val meals = listOf(
        Meal("Spinach Omelette", listOf("Eggs", "Spinach", "Tomato"), 320, "Whisk eggs, cook with spinach and tomato."),
        Meal("Chicken Rice Bowl", listOf("Chicken breast", "Rice", "Tomato"), 540, "Grill chicken, serve over rice with tomato."),
        Meal("Banana Yogurt Bowl", listOf("Banana", "Yogurt"), 260, "Slice banana over yogurt."),
        Meal("Tomato Egg Scramble", listOf("Eggs", "Tomato"), 210, "Scramble eggs with diced tomato.")
    )

    fun suggestMeals(fridgeItems: List<FridgeItem>): List<Meal> {
        val have = fridgeItems.map { it.name.lowercase() }.toSet()
        return meals.filter { meal -> meal.ingredients.all { it.lowercase() in have } }
    }
}
