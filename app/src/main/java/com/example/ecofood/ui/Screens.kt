package com.example.ecofood.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.Checkbox
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.example.ecofood.data.Meal

@Composable
fun HomeScreen(vm: MainViewModel, modifier: Modifier = Modifier) {
    val net = vm.caloriesIn - vm.caloriesBurned
    Column(
        modifier = modifier.fillMaxSize().padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Text("EcoFood", style = MaterialTheme.typography.headlineMedium)
        Card(modifier = Modifier.fillMaxWidth()) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Daily goal: ${vm.dailyGoal} kcal")
                Text("Calories in: ${vm.caloriesIn} kcal")
                Text("Burned (steps): ${vm.caloriesBurned} kcal")
                Text("Net: $net kcal")
            }
        }
        Card(modifier = Modifier.fillMaxWidth()) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Step sensor (step counter)", style = MaterialTheme.typography.titleMedium)
                Text("Steps today (since boot): ${vm.steps}")
                if (!vm.stepSensorAvailable) {
                    Text("Step counter sensor not available on this device.")
                } else {
                    Text("Move with your phone to update burned calories.")
                }
            }
        }
        Text("Suggested meals you can make: ${vm.suggestions.size}")
    }
}

@Composable
fun FridgeScreen(vm: MainViewModel, modifier: Modifier = Modifier) {
    LazyColumn(modifier = modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        item {
            Text("My Fridge", style = MaterialTheme.typography.headlineMedium)
            Text("Select what you have. Suggestions update automatically.")
            Spacer(Modifier.height(8.dp))
        }
        items(vm.fridgeItems, key = { it.name }) { item ->
            Card(modifier = Modifier.fillMaxWidth()) {
                Row(
                    modifier = Modifier.padding(12.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Checkbox(checked = true, onCheckedChange = { vm.toggleFridgeItem(item) })
                    Column(modifier = Modifier.weight(1f)) {
                        Text(item.name, style = MaterialTheme.typography.titleMedium)
                        Text("${item.calories} kcal • qty ${item.quantity}")
                    }
                }
            }
        }
        val all = com.example.ecofood.data.SampleData.fridge
        val missing = all.filter { a -> vm.fridgeItems.none { it.name == a.name } }
        if (missing.isNotEmpty()) {
            item { Spacer(Modifier.height(8.dp)); Text("Add items") }
            items(missing, key = { "add-${it.name}" }) { item ->
                Card(modifier = Modifier.fillMaxWidth()) {
                    Row(modifier = Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                        Checkbox(checked = false, onCheckedChange = { vm.toggleFridgeItem(item) })
                        Column(modifier = Modifier.weight(1f)) {
                            Text(item.name, style = MaterialTheme.typography.titleMedium)
                            Text("${item.calories} kcal • qty ${item.quantity}")
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun SuggestionsScreen(vm: MainViewModel, onSelect: (Meal) -> Unit, modifier: Modifier = Modifier) {
    val suggestions = vm.suggestions
    LazyColumn(modifier = modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        item {
            Text("Meal suggestions", style = MaterialTheme.typography.headlineMedium)
            Text("Based on your fridge items")
            Spacer(Modifier.height(8.dp))
        }
        if (suggestions.isEmpty()) {
            item { Text("No matches. Add more fridge items.") }
        } else {
            items(suggestions, key = { it.name }) { meal ->
                Card(modifier = Modifier.fillMaxWidth(), onClick = { onSelect(meal) }) {
                    Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text(meal.name, style = MaterialTheme.typography.titleMedium)
                        Text("${meal.calories} kcal")
                        Text("Uses: ${meal.ingredients.joinToString(", ")}")
                    }
                }
            }
        }
    }
}

@Composable
fun LogScreen(vm: MainViewModel, modifier: Modifier = Modifier) {
    LazyColumn(modifier = modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        item {
            Text("Meal log", style = MaterialTheme.typography.headlineMedium)
            Text("Total eaten: ${vm.caloriesIn} kcal")
            Spacer(Modifier.height(8.dp))
        }
        if (vm.loggedMeals.isEmpty()) {
            item { Text("No meals logged yet. Log one from Suggestions.") }
        } else {
            items(vm.loggedMeals.size) { idx ->
                val meal = vm.loggedMeals[idx]
                Card(modifier = Modifier.fillMaxWidth()) {
                    Column(modifier = Modifier.padding(16.dp)) {
                        Text(meal.name, style = MaterialTheme.typography.titleMedium)
                        Text("${meal.calories} kcal")
                    }
                }
            }
        }
    }
}

@Composable
fun MealDetailScreen(meal: Meal, onLog: () -> Unit, onBack: () -> Unit, modifier: Modifier = Modifier) {
    Column(modifier = modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(meal.name, style = MaterialTheme.typography.headlineMedium)
        Text("${meal.calories} kcal", style = MaterialTheme.typography.titleMedium)
        Text("Ingredients: ${meal.ingredients.joinToString(", ")}")
        Text("Steps")
        Text(meal.steps)
        Spacer(Modifier.height(8.dp))
        Button(onClick = onLog, modifier = Modifier.fillMaxWidth()) { Text("Log this meal") }
        Button(onClick = onBack, modifier = Modifier.fillMaxWidth()) { Text("Back") }
    }
}
