import { LightningElement } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";

export default class Demo extends LightningElement {
  isLoading = true;

  handleLoad() {
    this.isLoading = false;
  }

  handleSuccess() {
    this.dispatchEvent(
      new ShowToastEvent({
        title: "Success",
        message: "Contact created",
        variant: "success"
      })
    );
    this.reset();
  }

  handleError() {
    this.dispatchEvent(
      new ShowToastEvent({
        title: "Error",
        message:
          '"In the midst of chaos, there is also opportunity." — Sun Tzu',
        variant: "error"
      })
    );
  }

  reset() {
    const inputFields = this.template.querySelectorAll("lightning-input-field");
    if (inputFields) {
      inputFields.forEach((field) => {
        field.reset();
      });
    }
  }
}