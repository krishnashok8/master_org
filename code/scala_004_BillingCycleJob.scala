package com.masterorg.streaming.billing

import org.apache.spark.sql.SparkSession
import org.apache.spark.sql.functions._

// Monthly billing run: produce invoice rows from active subscriptions
// and post them to Snowflake invoice + outbox.
object BillingCycleJob {

  def main(args: Array[String]): Unit = {
    val cycleDate = java.time.LocalDate.parse(args(0))
    val spark = SparkSession.builder().appName(s"billing-$cycleDate").getOrCreate()

    val opts = Map(
      "sfURL"     -> sys.env("SF_URL"),
      "sfDatabase"-> sys.env("SF_DB"),
      "sfSchema"  -> sys.env("SF_SCHEMA"),
      "sfWarehouse"-> sys.env("SF_WH"),
      "sfUser"    -> sys.env("SF_USER"),
      "sfPassword"-> sys.env("SF_PWD"))

    val subs = spark.read.format("snowflake").options(opts)
      .option("query", "SELECT * FROM subscription WHERE status='ACTIVE'").load()
    val plans = spark.read.format("snowflake").options(opts)
      .option("query", "SELECT plan_code, monthly_amt, currency FROM plan").load()

    val invoices = subs.join(plans, "plan_code")
      .withColumn("invoice_id", expr("uuid()"))
      .withColumn("bill_dt", lit(cycleDate.toString).cast("date"))
      .withColumn("period_start", lit(cycleDate.withDayOfMonth(1).toString).cast("date"))
      .withColumn("period_end",   lit(cycleDate.withDayOfMonth(cycleDate.lengthOfMonth()).toString).cast("date"))
      .withColumnRenamed("monthly_amt", "amount_due")
      .select("invoice_id", "subscriber_id", "plan_code", "bill_dt",
              "period_start", "period_end", "amount_due", "currency")

    invoices.write.format("snowflake").options(opts)
      .option("dbtable", "invoice").mode("append").save()
  }
}
