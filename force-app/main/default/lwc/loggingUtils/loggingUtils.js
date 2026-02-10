import saveLog from '@salesforce/apex/LogService.upsertLog';
import saveLogDetail from '@salesforce/apex/LogService.insertLogDetail';

const createLog = async (log) => {
  try {
    let logId = await saveLog({
      record: log
    });

    return logId;
  } catch (error) {
    console.error();
  }

  return null;
};

const createLogDetail = async (logDetail) => {
  try {
    let logDetailId = await saveLogDetail({
      record: logDetail
    });

    return logDetailId;
  } catch (error) {
    console.error();
  }

  return null;
};

export { createLog, createLogDetail };