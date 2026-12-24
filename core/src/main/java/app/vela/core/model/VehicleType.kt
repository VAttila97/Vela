package app.vela.core.model

/**
 * Defines the vehicle type used for navigation and icon display. This enumeration
 * is used for display logic, icon selection, and distinguishing between different
 * vehicle profiles (e.g., a cargo truck vs. a family estate).
 */
enum class VehicleType {
    /** Standard passenger car. */
    CAR,
    /** A cargo/utility vehicle. */
    TRUCK,
    /** Wagon or estate car (e.g. Ford Focus Estate). */
    WAGON,
    ESTATE_WAGON,
    /** Bicycle (for bike-safe route planning). */
    BICYCLE,
    /** On foot (for walking directions). */
    PEDESTRIAN,
    /** Other/Unknown type, for when the vehicle isn't specified. */
    UNKNOWN
}