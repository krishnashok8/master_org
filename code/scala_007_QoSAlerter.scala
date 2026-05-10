package com.masterorg.streaming.qos

import akka.actor.typed.ActorSystem
import akka.stream.scaladsl.{Source, Sink}
import scala.concurrent.duration._
import scala.collection.mutable

// Sliding-window QoS alerter: emits an alert when buffering ratio > 5% over 5min.
class QoSAlerter(snk: Sink[QosAlert, _]) {

  case class Bucket(buffers: Long, total: Long)
  case class QosEvent(contentId: String, isBuffer: Boolean, ts: java.time.Instant)
  case class QosAlert(contentId: String, ratio: Double, ts: java.time.Instant)

  def consume(events: Source[QosEvent, _])(implicit sys: ActorSystem[_]) = {
    val state = mutable.Map.empty[String, Bucket]
    events.groupedWithin(500, 1.second).runForeach { batch =>
      val perContent = batch.groupBy(_.contentId)
      perContent.foreach { case (cid, evs) =>
        val b = state.getOrElseUpdate(cid, Bucket(0,0))
        val newB = Bucket(
          b.buffers + evs.count(_.isBuffer),
          b.total   + evs.size)
        state(cid) = newB
        if (newB.total >= 100 && (newB.buffers.toDouble / newB.total) > 0.05) {
          akka.stream.scaladsl.Source.single(QosAlert(cid, newB.buffers.toDouble/newB.total,
              java.time.Instant.now())).runWith(snk)
          state(cid) = Bucket(0, 0)
        }
      }
    }
  }
}
