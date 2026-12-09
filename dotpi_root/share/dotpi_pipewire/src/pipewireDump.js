import util from 'node:util';
import child_process from 'node:child_process';
const exec = util.promisify(child_process.exec);

export async function pipewireDump() {
  let pipewireData = null;
  try {
    const { stdout, stderr } = await exec('pw-dump');
    // console.log('pw-dump stdout:', stdout);
    if (stderr) {
      console.warn('pw-dump stderr:', stderr);
    }
    pipewireData = JSON.parse(stdout);
    return pipewireData;
  } catch (error) {
    console.error('Error with pw-dump:', error.message, error);
    return 2;
  }
}
