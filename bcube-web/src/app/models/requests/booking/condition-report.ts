/** booking-service's ConditionReportRequest: the cube's state at check-in or check-out. */
export interface ConditionReport {
  condition: 'OK' | 'ISSUE';
  /** Required for ISSUE. */
  description?: string;
  /** JPEG/PNG data URLs (or plain base64), at most the rules' incidentMaxImages. */
  images?: string[];
}
