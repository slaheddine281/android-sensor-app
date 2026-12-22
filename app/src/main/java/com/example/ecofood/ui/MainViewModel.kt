package com.example.ecofood.ui

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.ViewModel
import com.example.ecofood.data.FridgeItem
import com.example.ecofood.data.Meal
import com.example.ecofood.data.SampleData

class MainViewModel : ViewModel() {
    var fridgeItems by mutableStateOf(SampleData.fridge)
        private set
    var loggedMeals by mutableStateOf(listOf<Meal>())
        private set
    var dailyGoal by mutableIntStateOf(2000)
        private set
    var steps by mutableIntStateOf(0)
        private set
    var stepSensorAvailable by mutableStateOf(true)
        private set

    val suggestions: List<Meal>
        get() = SampleData.suggestMeals(fridgeItems)

    val caloriesIn: Int
        get() = loggedMeals.sumOf { it.calories }

    val caloriesBurned: Int
        get() = (steps * 0.04).toInt()

    fun toggleFridgeItem(item: FridgeItem) {
        fridgeItems = if (fridgeItems.any { it.name == item.name }) {
            fridgeItems.filterNot { it.name == item.name }
        } else {
            fridgeItems + item
        }
    }

    fun logMeal(meal: Meal) {
        loggedMeals = loggedMeals + meal
    }

    fun onSteps(totalSinceBoot: Float) {
        steps = totalSinceBoot.toInt()
    }

    fun setStepSensorAvailable(available: Boolean) {
        stepSensorAvailable = available
    }
}
