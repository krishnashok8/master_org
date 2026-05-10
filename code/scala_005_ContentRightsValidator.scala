package com.masterorg.streaming.rights

import java.time.LocalDate

case class RightsWindow(contentId: String, country: String, deviceClass: String,
                        startDt: LocalDate, endDt: LocalDate, license: String)

class ContentRightsValidator(repo: RightsRepo) {

  def canPlay(contentId: String, country: String, device: String,
              today: LocalDate = LocalDate.now()): Either[String, RightsWindow] = {
    val candidates = repo.windowsFor(contentId)
    val matched = candidates.filter(w =>
      w.country == country &&
      (w.deviceClass == "ANY" || w.deviceClass == device) &&
      !today.isBefore(w.startDt) &&
      !today.isAfter(w.endDt))
    matched.headOption match {
      case Some(w) => Right(w)
      case None    =>
        if (candidates.exists(_.country == country)) Left("WINDOW_OUT_OF_DATE")
        else                                         Left("GEO_BLOCKED")
    }
  }
}

trait RightsRepo { def windowsFor(contentId: String): List[RightsWindow] }
