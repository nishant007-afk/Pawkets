package com.habitpet.habit_pet

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

class PetWidget : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_pet)
            val prefs = HomeWidgetPlugin.getData(context)

            val petName = prefs.getString("pet_name", "Your Pet") ?: "Your Pet"
            val petLevel = prefs.getString("pet_level", "1") ?: "1"
            val petStage = prefs.getString("pet_stage", "Egg") ?: "Egg"
            val completed = (prefs.getString("habits_completed", "0") ?: "0").toIntOrNull() ?: 0
            val total = (prefs.getString("habits_total", "0") ?: "0").toIntOrNull() ?: 0
            val streak = (prefs.getString("current_streak", "0") ?: "0").toIntOrNull() ?: 0
            val leftNow = (prefs.getString("left_current_hour", "0") ?: "0").toIntOrNull() ?: 0
            val windowLabel = prefs.getString("current_window_label", "now") ?: "now"

            views.setTextViewText(R.id.widget_pet_name, "$petName · Lv.$petLevel")
            views.setTextViewText(R.id.widget_pet_stage, petStage)
            views.setTextViewText(R.id.widget_streak, if (streak > 0) "🔥 $streak" else "0d")

            val progress = if (total > 0) ((completed * 100f) / total).toInt().coerceIn(0, 100) else 0
            views.setProgressBar(R.id.widget_progress, 100, progress, false)

            if (total == 0) {
                views.setTextViewText(R.id.widget_habits, "Start your first ritual")
                views.setTextViewText(R.id.widget_next_label, "Left now")
                views.setTextViewText(R.id.widget_habit_1, "Add a habit in Pawkets")
                views.setViewVisibility(R.id.widget_habit_1, View.VISIBLE)
                views.setViewVisibility(R.id.widget_habit_2, View.GONE)
                views.setViewVisibility(R.id.widget_habit_3, View.GONE)
            } else if (completed >= total) {
                views.setTextViewText(R.id.widget_habits, "$completed/$total rituals done")
                views.setTextViewText(R.id.widget_next_label, "All done")
                views.setTextViewText(R.id.widget_habit_1, "All rituals complete today")
                views.setViewVisibility(R.id.widget_habit_1, View.VISIBLE)
                views.setViewVisibility(R.id.widget_habit_2, View.GONE)
                views.setViewVisibility(R.id.widget_habit_3, View.GONE)
            } else {
                val remaining = (total - completed).coerceAtLeast(0)
                views.setTextViewText(R.id.widget_habits, "$completed/$total rituals · $remaining left")
                val label = if (windowLabel == "now") "Left now" else "Left this $windowLabel"
                views.setTextViewText(R.id.widget_next_label, label)
                val countText = if (leftNow == 1) "1 habit left" else "$leftNow habits left"
                views.setTextViewText(R.id.widget_habit_1, countText)
                views.setViewVisibility(R.id.widget_habit_1, View.VISIBLE)
                views.setViewVisibility(R.id.widget_habit_2, View.GONE)
                views.setViewVisibility(R.id.widget_habit_3, View.GONE)
            }

            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launchIntent != null) {
                val pendingIntent = PendingIntent.getActivity(
                    context,
                    appWidgetId,
                    launchIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
