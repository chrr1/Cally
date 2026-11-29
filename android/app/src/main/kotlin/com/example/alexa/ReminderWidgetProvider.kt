package com.example.alexa

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Paint
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class ReminderWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_reminder_layout)

            // Header title
            val headerTitle = widgetData.getString("header_title", "Semua pengingat  ▼")
            views.setTextViewText(R.id.widget_header_title, headerTitle)

            // Open app on click
            val intent = Intent(context, MainActivity::class.java).apply {
                action = "ACTION_OPEN_ADD_REMINDER"
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_btn_add, pendingIntent)
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            // Item 1
            val item1Title = widgetData.getString("item_1_title", "presentasi maket dan pengumpulan t...")
            val item1Sub = widgetData.getString("item_1_sub", "Jum, 6 Nov, 08.00")
            val item1Done = widgetData.getBoolean("item_1_done", false)

            views.setTextViewText(R.id.item_1_title, item1Title)
            views.setTextViewText(R.id.item_1_subtitle, item1Sub)
            if (item1Done) {
                views.setInt(R.id.item_1_title, "setPaintFlags", Paint.STRIKE_THRU_TEXT_FLAG or Paint.ANTI_ALIAS_FLAG)
                views.setImageViewResource(R.id.item_1_circle, R.drawable.widget_circle_checked)
            } else {
                views.setInt(R.id.item_1_title, "setPaintFlags", Paint.ANTI_ALIAS_FLAG)
                views.setImageViewResource(R.id.item_1_circle, R.drawable.widget_circle_amber)
            }

            // Item 2
            val item2Title = widgetData.getString("item_2_title", "maket b3 pl")
            val item2Sub = widgetData.getString("item_2_sub", "Jum, 6 Nov, 08.00")
            val item2Done = widgetData.getBoolean("item_2_done", false)

            views.setTextViewText(R.id.item_2_title, item2Title)
            views.setTextViewText(R.id.item_2_subtitle, item2Sub)
            if (item2Done) {
                views.setInt(R.id.item_2_title, "setPaintFlags", Paint.STRIKE_THRU_TEXT_FLAG or Paint.ANTI_ALIAS_FLAG)
                views.setImageViewResource(R.id.item_2_circle, R.drawable.widget_circle_checked)
            } else {
                views.setInt(R.id.item_2_title, "setPaintFlags", Paint.ANTI_ALIAS_FLAG)
                views.setImageViewResource(R.id.item_2_circle, R.drawable.widget_circle_amber)
            }

            // Item 3
            val item3Title = widgetData.getString("item_3_title", "tugas std")
            val item3Sub = widgetData.getString("item_3_sub", "Sel, 17 Nov, 08.00")
            val item3Done = widgetData.getBoolean("item_3_done", false)

            views.setTextViewText(R.id.item_3_title, item3Title)
            views.setTextViewText(R.id.item_3_subtitle, item3Sub)
            if (item3Done) {
                views.setInt(R.id.item_3_title, "setPaintFlags", Paint.STRIKE_THRU_TEXT_FLAG or Paint.ANTI_ALIAS_FLAG)
                views.setImageViewResource(R.id.item_3_circle, R.drawable.widget_circle_checked)
            } else {
                views.setInt(R.id.item_3_title, "setPaintFlags", Paint.ANTI_ALIAS_FLAG)
                views.setImageViewResource(R.id.item_3_circle, R.drawable.widget_circle_amber)
            }

            // Item 4
            val item4Title = widgetData.getString("item_4_title", "audiensi")
            val item4Sub = widgetData.getString("item_4_sub", "Kam, 19 Nov, 16.00")
            val item4Done = widgetData.getBoolean("item_4_done", false)

            views.setTextViewText(R.id.item_4_title, item4Title)
            views.setTextViewText(R.id.item_4_subtitle, item4Sub)
            if (item4Done) {
                views.setInt(R.id.item_4_title, "setPaintFlags", Paint.STRIKE_THRU_TEXT_FLAG or Paint.ANTI_ALIAS_FLAG)
                views.setImageViewResource(R.id.item_4_circle, R.drawable.widget_circle_checked)
            } else {
                views.setInt(R.id.item_4_title, "setPaintFlags", Paint.ANTI_ALIAS_FLAG)
                views.setImageViewResource(R.id.item_4_circle, R.drawable.widget_circle_cyan)
            }

            // Item 5
            val item5Title = widgetData.getString("item_5_title", "praktikum hifb")
            val item5Sub = widgetData.getString("item_5_sub", "Jum, 20 Nov, 08.00")
            val item5Done = widgetData.getBoolean("item_5_done", false)

            views.setTextViewText(R.id.item_5_title, item5Title)
            views.setTextViewText(R.id.item_5_subtitle, item5Sub)
            if (item5Done) {
                views.setInt(R.id.item_5_title, "setPaintFlags", Paint.STRIKE_THRU_TEXT_FLAG or Paint.ANTI_ALIAS_FLAG)
                views.setImageViewResource(R.id.item_5_circle, R.drawable.widget_circle_checked)
            } else {
                views.setInt(R.id.item_5_title, "setPaintFlags", Paint.ANTI_ALIAS_FLAG)
                views.setImageViewResource(R.id.item_5_circle, R.drawable.widget_circle_purple)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
