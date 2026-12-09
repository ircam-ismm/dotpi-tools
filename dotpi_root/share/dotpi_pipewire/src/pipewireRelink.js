import * as echo from '@dotpi/javascript/echo.js';

import util from 'node:util';
import child_process from 'node:child_process';

import { pipewireDump } from './pipewireDump.js';

const exec = util.promisify(child_process.exec);

export async function pipewireRelink({
  pipewireData = null,
} = {}) {
  echo.info('pipewireRelink: checking pipewire service status...');

  try {
    const { error, stdout, stderr } = await exec('systemctl --user is-active "pipewire"');
    if(error && error.code !== 0
      || stdout.trim() !== 'active') {
      echo.warning('pipewireRelink: pipewire service is not active');
      return 1;
    }
  } catch (error) {
    echo.error('pipewireRelink: systemctl error:', error.message, error);
    return 1;
  }

  if (!pipewireData) {
    try {
      pipewireData = await pipewireDump();
    } catch (error) {
      echo.error('pipewireRelink: pipewireDump error:', error.message, error);
      return 2;
    }
  }

  const playbackNodes = pipewireData.filter( (e) => {
    return e.type === "PipeWire:Interface:Node"
      && e.info
      && e.info.props
      && typeof e.info.props['client.id'] !== 'undefined'
      && e.info.props['media.type'] === 'Audio'
  });

  if (playbackNodes.length === 0) {
    // console.warn('pipewireRelink: no playback node');
    // no error
    return 0;
  }

  const outputNodes = pipewireData.filter( (e) => {
    return e.type === "PipeWire:Interface:Node"
      && e.info
      // && e.info['max-input-ports'] > 1
      && e.info.props
      && e.info.props['media.class'] === 'Audio/Sink';
  });

  if (outputNodes.length === 0) {
    echo.warning('pipewireRelink: no output node');
    // no error
    return 0;
  }
  else if (outputNodes.length > 1) {
    echo.warning('pipewireRelink: multiple output nodes');
  }

  for(let p = 0; p < playbackNodes.length; ++p) {
    for(let o = 0; o < outputNodes.length; ++o) {
      const playbackIndex = playbackNodes[p].id;
      const outputIndex = outputNodes[o].id;
      const commandString = `pw-link ${playbackIndex} ${outputIndex}`;
      try {
        // console.log(commandString);
        const {stdout, stderr} = await exec(commandString);
        // console.log('pw-link stdout:', stdout);
        if(stderr) {
          console.warn('pw-link stderr:', stderr);
        }
      } catch(error) {
        // error when linking nodes instead of ports: ignore
        // console.error( `Error with ${commandString}:`, error.message, error);
        continue;
      }
    }
  }

  return 0;
}
