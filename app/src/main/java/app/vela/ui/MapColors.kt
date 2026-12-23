package app.vela.ui

import android.content.Context
import androidx.compose.runtime.mutableStateOf

/**
 * Process-wide map color-set pick (same reactive-holder shape as AppTheme/UiScale).
 * The compiled sets are Modern (the Google-app-sampled default), Classic (the archived
 * white-road and soft-yellow-motorway look), Contrast (warm streets on slate at night),
 * Neon (teal streets and coral highways at night), and Coastal (pastel coasts by day,
 * indigo and violet at night). The user's pick persists in `map_palette`; with no pick,
 * the signed calibration bundle's `defaultMapPalette` decides (pushed by MapViewModel
 * at init), so the fleet default can change remotely without an app release.
 */
object MapColors {
    const val MODERN = "modern"
    const val CLASSIC = "classic"
    const val CONTRAST = "contrast"
    const val NEON = "neon"
    const val COASTAL = "coastal"

    /** The user's explicit pick, or "" when they never chose. */
    val picked = mutableStateOf("")

    /** The calibration bundle's fleet default (pushed by the VM once the store loads). */
    val remoteDefault = mutableStateOf(MODERN)

    fun init(context: Context) {
        picked.value = context.getSharedPreferences("vela_settings", Context.MODE_PRIVATE)
            .getString("map_palette", "") ?: ""
    }

    fun set(context: Context, palette: String) {
        picked.value = palette
        context.getSharedPreferences("vela_settings", Context.MODE_PRIVATE)
            .edit().putString("map_palette", palette).apply()
    }

    /** The palette to draw with right now. */
    fun current(): String = picked.value.ifBlank { remoteDefault.value }

    fun classic(): Boolean = current() == CLASSIC
    fun contrast(): Boolean = current() == CONTRAST
    fun neon(): Boolean = current() == NEON
    fun coastal(): Boolean = current() == COASTAL
}
