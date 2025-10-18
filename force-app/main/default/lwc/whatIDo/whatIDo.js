import { LightningElement, wire } from "lwc";

import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { refreshApex } from "@salesforce/apex";
import userId from "@salesforce/user/Id";

import hasPermission from "@salesforce/customPermission/WhatIDo";

import getDebugLogs from "@salesforce/apex/WhatIDoController.getDebugLogs";
import startAnalysis from "@salesforce/apex/WhatIDoController.startAnalysis";
import startFileAnalysis from "@salesforce/apex/WhatIDoController.startFileAnalysis";

import labels from "./labels";

const COLUMNS = [
  { label: labels.Column_User, fieldName: "User" },
  { label: labels.Column_ID, fieldName: "Id" },
  { label: labels.Column_Application, fieldName: "Application" },
  { label: labels.Column_Operation, fieldName: "Operation" },
  {
    label: labels.Column_Time,
    fieldName: "StartTime",
    type: "date",
    typeAttributes: {
      year: "numeric",
      month: "numeric",
      day: "numeric",
      hour: "2-digit",
      minute: "2-digit"
    }
  },
  { label: labels.Column_Status, fieldName: "Status" },
  { label: labels.Column_Size, fieldName: "Size" }
];

const LIMITS = [
  { label: "5", value: "5" },
  { label: "10", value: "10" },
  { label: "25", value: "25" },
  { label: "50", value: "50" },
  { label: "100", value: "100" }
];

const DEFAULT_LIMIT = "10";
const MAX_HEAP_SIZE = 12000000;

const ACCEPTED_FILE_FORMATS = [".log"];

export default class WhatIDo extends LightningElement {
  logs;
  selectedRows;
  unselectableRowIds;
  userId = userId;
  label = labels;
  columns = COLUMNS;
  limits = LIMITS;
  limit = DEFAULT_LIMIT;
  acceptedFileFormats = ACCEPTED_FILE_FORMATS;
  spinnerAltText = labels.Spinner_Fetching_Logs;
  showSpinner = true;
  logId;

  get hasPermission() {
    return hasPermission;
  }

  get isDisabled() {
    return !this.logId;
  }

  refreshedLogs;
  @wire(getDebugLogs, {
    userId: "$userId",
    queryLimit: "$limit"
  })
  wiredLogs(result) {
    this.logs = [];
    this.unselectableRowIds = [];
    this.refreshedlogs = result;

    const { data, error } = result;
    if (data) {
      data.forEach((l) => {
        const log = { ...l };
        log.User = l.LogUser.Name;
        log.Size = this.formatFileSize(l.LogLength);

        this.logs.push(log);

        if (log.LogLength > MAX_HEAP_SIZE) {
          this.unselectableRowIds.push(log.Id);
        }
      });

      this.showSpinner = false;
    } else if (error) {
      console.error(error);
      this.showError(labels.Error_Fetching);
      this.showSpinner = false;
    }
  }

  formatFileSize(logLength) {
    if (logLength > 999999) {
      return `${new Intl.NumberFormat().format((logLength / 1000000).toFixed(2))} ${labels.Length_Megabytes}`;
    } else if (logLength > 999) {
      return `${new Intl.NumberFormat().format((logLength / 1000).toFixed(2))} ${labels.Length_Kilobytes}`;
    }
    return `${new Intl.NumberFormat().format(logLength)} ${labels.Length_Bytes}`;
  }

  handleUserChange(event) {
    this.spinnerAltText = labels.Spinner_Fetching_Logs;
    this.showSpinner = true;
    this.userId = event.detail.recordId;
  }

  handleLimitChange(event) {
    this.spinnerAltText = labels.Spinner_Fetching_Logs;
    this.showSpinner = true;
    this.limit = event.detail.value;
  }

  async handleRefresh() {
    this.spinnerAltText = labels.Spinner_Fetching_Logs;
    this.showSpinner = true;

    try {
      await refreshApex(this.refreshedlogs);
    } catch (error) {
      console.error(labels.Error_Fetching);
      this.showError(error);
    } finally {
      this.showSpinner = false;
    }
  }

  handleRowSelection(event) {
    this.logId = event.detail.config.value;

    if (this.unselectableRowIds.includes(this.logId)) {
      this.dispatchEvent(
        new ShowToastEvent({
          title: labels.Warning,
          message: labels.Error_Heap_Size,
          variant: "warning"
        })
      );
      this.selectedRows = [];
      this.logId = null;
    }
  }

  async handleUploadFinished(event) {
    const file = event.detail.files[0];

    try {
      await startFileAnalysis({
        fileId: file.contentVersionId,
        documentId: file.documentId,
        fileName: file.name
      });
      this.showSuccess();
    } catch (error) {
      console.error(error);
      this.showError(labels.Error_Analysis);
    } finally {
      this.showSpinner = false;
    }
  }

  async handleLogRequest() {
    this.spinnerAltText = labels.Spinner_Analyzing_Log;
    this.showSpinner = true;

    try {
      await startAnalysis({ logId: this.logId });
      this.showSuccess();
    } catch (error) {
      console.error(error);
      this.showError(labels.Error_Analysis);
    } finally {
      this.showSpinner = false;
    }
  }

  showSuccess() {
    this.dispatchEvent(
      new ShowToastEvent({
        title: labels.Success,
        message: labels.Success_Message,
        variant: "success"
      })
    );
  }

  showError(error) {
    this.dispatchEvent(
      new ShowToastEvent({
        title: labels.Error,
        message: error,
        variant: "error"
      })
    );
  }
}