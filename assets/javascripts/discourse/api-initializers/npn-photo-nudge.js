import { apiInitializer } from "discourse/lib/api";
import NpnPhotoNudge from "../components/npn-photo-nudge.gjs";

export default apiInitializer((api) => {
  api.renderInOutlet("above-main-container", NpnPhotoNudge);
});
