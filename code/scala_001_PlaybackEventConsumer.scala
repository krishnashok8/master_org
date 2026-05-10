package com.masterorg.streaming.ingest

import akka.actor.typed.ActorSystem
import akka.kafka.{ConsumerSettings, Subscriptions}
import akka.kafka.scaladsl.Consumer
import akka.stream.scaladsl.Sink
import org.apache.kafka.common.serialization.StringDeserializer
import io.circe.parser.decode
import io.circe.generic.auto._

import scala.concurrent.Future

object PlaybackEventConsumer {

  case class PlaybackEvent(sessionId: String, subscriberId: String, contentId: String,
                           ts: String, eventType: String, watchSeconds: Long, bandwidthKbps: Int)

  def run()(implicit sys: ActorSystem[_]): Future[akka.Done] = {
    val settings = ConsumerSettings(sys, new StringDeserializer, new StringDeserializer)
      .withBootstrapServers(sys.settings.config.getString("kafka.bootstrap"))
      .withGroupId("playback-ingest")
      .withProperty("auto.offset.reset", "earliest")

    Consumer.plainSource(settings, Subscriptions.topics("playback.events"))
      .mapAsync(8) { rec =>
        decode[PlaybackEvent](rec.value()) match {
          case Right(ev) => SnowflakeWriter.append(ev)
          case Left(err) => Future.successful(())  // dead-letter handled elsewhere
        }
      }
      .runWith(Sink.ignore)(sys)
  }
}

object SnowflakeWriter {
  import scala.concurrent.{ExecutionContext, Future}
  import java.sql.{Connection, DriverManager}
  import scala.util.Using

  private lazy val conn: Connection = DriverManager.getConnection(sys.env("SNOWFLAKE_URL"))

  def append(ev: PlaybackEventConsumer.PlaybackEvent)
            (implicit ec: ExecutionContext): Future[Unit] = Future {
    Using(conn.prepareStatement(
      "INSERT INTO stg_playback_event " +
      "(session_id, subscriber_id, content_id, event_ts, event_type, watch_seconds, bw_kbps) " +
      "VALUES (?,?,?,?,?,?,?)"
    )) { ps =>
      ps.setString(1, ev.sessionId);     ps.setString(2, ev.subscriberId)
      ps.setString(3, ev.contentId);     ps.setString(4, ev.ts)
      ps.setString(5, ev.eventType);     ps.setLong  (6, ev.watchSeconds)
      ps.setInt   (7, ev.bandwidthKbps); ps.executeUpdate()
    }
  }
}
