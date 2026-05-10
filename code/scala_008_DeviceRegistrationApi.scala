package com.masterorg.streaming.devices

import akka.http.scaladsl.server.Directives._
import akka.http.scaladsl.server.Route
import io.circe.generic.auto._
import io.circe.syntax._

case class RegisterRequest(subscriberId: String, deviceCode: String, deviceClass: String, model: String)
case class RegisterResponse(deviceId: String, status: String)

class DeviceRegistrationApi(repo: DeviceRepo, limiter: DeviceLimiter) {

  val route: Route = path("v1" / "devices" / "register") {
    post {
      entity(akka.http.scaladsl.unmarshalling.Unmarshaller.byteStringUnmarshaller.map(_.utf8String)) { raw =>
        val req = io.circe.parser.decode[RegisterRequest](raw).fold(throw _, identity)
        if (!limiter.canRegister(req.subscriberId))
          complete(akka.http.scaladsl.model.StatusCodes.TooManyRequests -> "device cap reached")
        else {
          val deviceId = java.util.UUID.randomUUID().toString
          repo.add(req.subscriberId, deviceId, req.deviceCode, req.deviceClass, req.model)
          complete(RegisterResponse(deviceId, "REGISTERED").asJson.noSpaces)
        }
      }
    }
  }
}

trait DeviceRepo    { def add(sub: String, dev: String, code: String, cls: String, model: String): Unit }
trait DeviceLimiter { def canRegister(subscriberId: String): Boolean }
