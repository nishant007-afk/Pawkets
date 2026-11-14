package com.habitpet.habit_pet

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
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
            val completed = prefs.getString("habits_completed", "0") ?: "0"
            val total = prefs.getString("habits_total", "0") ?: "0"
            val streak = prefs.getString("current_streak", "0") ?: "0"

            views.setTextViewText(R.id.widget_pet_name, "$petName Lv.$petLevel")
            views.setTextViewText(R.id.widget_habits, "$completed/$total habits today")
            views.setTextViewText(R.id.widget_streak, "$streak day streak")

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
