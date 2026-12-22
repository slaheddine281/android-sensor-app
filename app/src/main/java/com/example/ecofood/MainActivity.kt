package com.example.ecofood

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.viewModels
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.List
import androidx.compose.material.icons.filled.ShoppingCart
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.core.content.ContextCompat
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import com.example.ecofood.data.Meal
import com.example.ecofood.ui.FridgeScreen
import com.example.ecofood.ui.HomeScreen
import com.example.ecofood.ui.LogScreen
import com.example.ecofood.ui.MainViewModel
import com.example.ecofood.ui.MealDetailScreen
import com.example.ecofood.ui.SuggestionsScreen

class MainActivity : ComponentActivity(), SensorEventListener {
    private val vm: MainViewModel by viewModels()
    private var sensorManager: SensorManager? = null
    private var stepSensor: Sensor? = null

    private val permissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) registerStepSensor() else vm.setStepSensorAvailable(false)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        stepSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        vm.setStepSensorAvailable(stepSensor != null)
        requestStepPermissionAndRegister()
        setContent {
            MaterialThemeApp(vm = vm)
        }
    }

    private fun requestStepPermissionAndRegister() {
        if (stepSensor == null) {
            vm.setStepSensorAvailable(false)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val granted = ContextCompat.checkSelfPermission(
                this, Manifest.permission.ACTIVITY_RECOGNITION
            ) == PackageManager.PERMISSION_GRANTED
            if (granted) registerStepSensor() else permissionLauncher.launch(Manifest.permission.ACTIVITY_RECOGNITION)
        } else {
            registerStepSensor()
        }
    }

    private fun registerStepSensor() {
        stepSensor?.let {
            sensorManager?.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
        }
    }

    override fun onResume() {
        super.onResume()
        if (stepSensor != null) registerStepSensor()
    }

    override fun onPause() {
        super.onPause()
        sensorManager?.unregisterListener(this)
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event?.sensor?.type == Sensor.TYPE_STEP_COUNTER) {
            val total = event.values.firstOrNull() ?: return
            vm.onSteps(total)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
}

private data class NavItem(val route: String, val label: String, val icon: androidx.compose.ui.graphics.vector.ImageVector)

@Composable
private fun MaterialThemeApp(vm: MainViewModel) {
    val navController = rememberNavController()
    var selectedMeal by remember { mutableStateOf<Meal?>(null) }
    val items = listOf(
        NavItem("home", "Home", Icons.Filled.Home),
        NavItem("fridge", "Fridge", Icons.Filled.ShoppingCart),
        NavItem("suggestions", "Suggest", Icons.Filled.Favorite),
        NavItem("log", "Log", Icons.Filled.List)
    )

    androidx.compose.material3.MaterialTheme {
        Scaffold(
            bottomBar = {
                NavigationBar {
                    val navBackStackEntry by navController.currentBackStackEntryAsState()
                    val currentRoute = navBackStackEntry?.destination?.route
                    items.forEach { item ->
                        NavigationBarItem(
                            selected = currentRoute == item.route,
                            onClick = {
                                navController.navigate(item.route) {
                                    popUpTo(navController.graph.findStartDestination().id) { saveState = true }
                                    launchSingleTop = true
                                    restoreState = true
                                }
                            },
                            icon = { Icon(item.icon, contentDescription = item.label) },
                            label = { Text(item.label) }
                        )
                    }
                }
            }
        ) { innerPadding ->
            NavHost(
                navController = navController,
                startDestination = "home",
                modifier = Modifier.padding(innerPadding)
            ) {
                composable("home") { HomeScreen(vm) }
                composable("fridge") { FridgeScreen(vm) }
                composable("suggestions") {
                    SuggestionsScreen(vm, onSelect = { meal ->
                        selectedMeal = meal
                        navController.navigate("detail")
                    })
                }
                composable("log") { LogScreen(vm) }
                composable("detail") {
                    val meal = selectedMeal
                    if (meal != null) {
                        MealDetailScreen(
                            meal = meal,
                            onLog = { vm.logMeal(meal); navController.popBackStack() },
                            onBack = { navController.popBackStack() }
                        )
                    } else {
                        Text("No meal selected")
                    }
                }
            }
        }
    }
}
