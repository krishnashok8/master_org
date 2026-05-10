package com.masterorg.streaming.recs

import org.apache.spark.sql.{SparkSession, DataFrame}
import org.apache.spark.sql.functions._
import org.apache.spark.ml.recommendation.ALS

// Nightly batch — trains ALS model from view_session implicit feedback,
// writes top-100 recommendations per subscriber to Snowflake.
object RecommendationsBatch {

  def main(args: Array[String]): Unit = {
    val spark = SparkSession.builder()
      .appName("recs-batch")
      .config("spark.sql.shuffle.partitions", "400")
      .getOrCreate()
    import spark.implicits._

    val sf = spark.read.format("snowflake").options(sfOpts())
      .option("query", """
          SELECT subscriber_id, content_id,
                 LEAST(watch_seconds/600.0, 1.0) AS rating
          FROM   view_session
          WHERE  session_start >= DATEADD(day, -90, CURRENT_TIMESTAMP)""")
      .load()
      .cache()

    val users    = sf.select("subscriber_id").distinct().withColumn("u", monotonically_increasing_id())
    val items    = sf.select("content_id").distinct().withColumn("i", monotonically_increasing_id())
    val training = sf.join(users, "subscriber_id").join(items, "content_id")
                      .select($"u".cast("int"), $"i".cast("int"), $"rating".cast("float"))

    val model = new ALS()
      .setUserCol("u").setItemCol("i").setRatingCol("rating")
      .setRank(64).setRegParam(0.05).setMaxIter(15).setImplicitPrefs(true)
      .fit(training)

    val recs: DataFrame = model.recommendForAllUsers(100)
      .join(users, $"u" === users("u")).select($"subscriber_id", $"recommendations")

    recs.write.format("snowflake").options(sfOpts())
      .option("dbtable", "subscriber_recs_v2")
      .mode("overwrite").save()
  }

  private def sfOpts(): Map[String, String] = Map(
    "sfURL"      -> sys.env("SF_URL"),
    "sfDatabase" -> sys.env("SF_DB"),
    "sfSchema"   -> sys.env("SF_SCHEMA"),
    "sfWarehouse"-> sys.env("SF_WAREHOUSE"),
    "sfUser"     -> sys.env("SF_USER"),
    "sfPassword" -> sys.env("SF_PASSWORD")
  )
}
