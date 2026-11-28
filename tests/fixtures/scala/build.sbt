ThisBuild / scalaVersion := "3.3.4"
ThisBuild / version := "0.1.0"

lazy val root = (project in file("."))
  .settings(
    name := "fixture",
    libraryDependencies += "org.scalameta" %% "munit" % "1.0.3" % Test
  )
