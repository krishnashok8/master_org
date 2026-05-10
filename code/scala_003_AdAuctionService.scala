package com.masterorg.streaming.ads

import akka.actor.typed.ActorSystem
import akka.http.scaladsl.server.Directives._
import akka.http.scaladsl.server.Route
import akka.http.scaladsl.model.StatusCodes._
import io.circe.generic.auto._
import io.circe.syntax._

import scala.concurrent.{ExecutionContext, Future}

case class AdRequest(userId: String, contentId: String, slotId: String, geo: String)
case class AdResponse(campaignId: String, creativeUrl: String, priceCpm: Double)

class AdAuctionService(catalog: CampaignCatalog, score: AdScorer)(implicit ec: ExecutionContext) {

  val route: Route = path("v1" / "ad" / "auction") {
    post {
      entity(akka.http.scaladsl.unmarshalling.Unmarshaller.byteStringUnmarshaller.map(_.utf8String)) { body =>
        val req = io.circe.parser.decode[AdRequest](body).getOrElse(
          throw new IllegalArgumentException("bad request"))
        val winnerF: Future[Option[AdResponse]] = catalog.eligibleFor(req).map { campaigns =>
          campaigns
            .map(c => (c, score.predictCtr(req, c) * c.bidCpm))
            .filter(_._2 > 0.0)
            .sortBy(-_._2)
            .headOption
            .map(t => AdResponse(t._1.id, t._1.creativeUrl, t._2))
        }
        onSuccess(winnerF) {
          case Some(ad) => complete(ad.asJson.noSpaces)
          case None     => complete(NoContent)
        }
      }
    }
  }
}

trait CampaignCatalog { def eligibleFor(req: AdRequest): Future[List[Campaign]] }
case class Campaign(id: String, creativeUrl: String, bidCpm: Double, geos: Set[String], dailyCapMet: Boolean)
trait AdScorer       { def predictCtr(req: AdRequest, c: Campaign): Double }
