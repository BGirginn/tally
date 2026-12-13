package dev.tallyapp.tally

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.ui.unit.dp
import androidx.glance.Button
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.provideContent
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.padding

class TallyWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget = TallyWidget()
}

class TallyWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        fun open(action: String) = actionStartActivity(
            Intent(context, MainActivity::class.java).apply {
                this.action = Intent.ACTION_VIEW
                data = Uri.parse("tally://widget/$action")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
        )
        val turkish = context.resources.configuration.locales[0].language == "tr"
        provideContent {
            Column(GlanceModifier.padding(6.dp)) {
                Button("Tally   +1", open("increment"))
                Row {
                    Button(if (turkish) "Başlat" else "Start", open("start"))
                    Button(if (turkish) "Bitir" else "Finish", open("finish"))
                }
            }
        }
    }
}
