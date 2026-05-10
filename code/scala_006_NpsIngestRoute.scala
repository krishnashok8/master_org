package com.masterorg.streaming.feedback

import akka.http.scaladsl.server.Directives._
import akka.http.scaladsl.server.Route
import akka.http.scaladsl.unmarshalling.Unmarshaller
import io.circe.generic.auto._
import io.circe.parser.decode

import scala.concurrent.Future

case class NpsResponse(subscriberId: String, npsScore: Int, comment: Option[String], appVersion: String)

class NpsIngestRoute(repo: NpsRepo) {

  val route: Route = path("v1" / "nps") {
    post {
      entity(Unmarshaller.byteStringUnmarshaller.map(_.utf8String)) { body =>
        decode[NpsResponse](body) match {
          case Right(n) =>
            require(n.npsScore >= 0 && n.npsScore <= 10, "score 0..10")
            onSuccess(repo.persist(n)) { _ => complete("ok") }
          case Left(err) => complete(akka.http.scaladsl.model.StatusCodes.BadRequest -> err.getMessage)
        }
      }
    }
  }
}

trait NpsRepo { def persist(n: NpsResponse): Future[Long] }
