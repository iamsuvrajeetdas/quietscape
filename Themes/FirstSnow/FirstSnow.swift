import AppKit

let firstSnow = Theme(
    id: "first-snow", name: "First Snow", icon: "snowflake",
    mood: "The first snow of the year, and an owl to count it",
    ground: rgb(20, 27, 40),
    ink: rgb(104, 118, 138),
    animation: { SnowLayer($0) },
    mascot: .owl,
    bar: snowballFight)
