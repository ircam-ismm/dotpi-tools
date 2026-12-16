#!/bin/bash

dotpi_audio_device_supported=(
  'default'
  'none'
  'headphones'
  'bluetooth'
  'hifiberry amp+'
  'hifiberry amp2'
  'hifiberry amp3'
  'hifiberry amp4 pro'
  'hifiberry amp4'
  'hifiberry beocreate'
  'hifiberry dac for raspberry pi 1'
  'hifiberry dac zero'
  'hifiberry dac+ adc pro'
  'hifiberry dac+ adc'
  'hifiberry dac+ dsp'
  'hifiberry dac+ light'
  'hifiberry dac+ rtc'
  'hifiberry dac+ standard'
  'hifiberry dac2 hd'
  'hifiberry digi+ pro'
  'hifiberry digi+'
  'hifiberry miniamp'
  'hifiberry pro'
  'iqaudio codec zero'
  'iqaudio dac pro'
  'iqaudio dac+'
  'iqaudio digiamp+'
  'raspberry pi codec zero'
  'raspberry pi dac pro'
  'raspberry pi dac+'
  'raspberry pi digiamp+'
  'raspiaudio mic+ v1'
  'raspiaudio mic+ v2'
  'raspiaudio mic+ v3'
  'raspiaudio ultra'
  'ue boom 2'
  'ue boom 3'
  'ue megaboom 2'
  'ue megaboom 3'
)

dotpi_audio_device_is_analog() {
  audio_device="${1:-$dotpi_audio_device}"
  case "$audio_device" in
    'headphones')
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

_dotpi_audio_device_get_options() {

  _echo_empty_option_error() {
    dotpi_echo_error "$1 requires a non-empty option argument."
  }

  # From http://mywiki.wooledge.org/BashFAQ/035

  while true ; do
    case $1 in

      -h|-\?|--help)
        _dotpi_usage    # Display a usage synopsis.
        return 0
        ;;

      -m|--model)       # Takes an option argument; ensure it has been specified.
        if [ -z "$2" ] ; then
            _dotpi_usage
            _echo_empty_option_error "$1"
            return 1
        else
            model="$2"
            shift
        fi
        ;;

      -c|--config)       # Takes an option argument; ensure it has been specified.
        if [ -z "$2" ] ; then
            _dotpi_usage
            _echo_empty_option_error "$1"
            return 1
        else
            config_file="$2"
            shift
        fi
        ;;

      --)              # End of all options.
        shift
        break
        ;;

      -?*) # Unknown
        _dotpi_usage
        dotpi_echo_error "Unknown option: $1"
        return 1
        ;;

      *)               # Default case: No more options, so break out of the loop.
        break

    esac

    shift
  done

}

dotpi_audio_device_model_normalise() {
  echo "$1" | tr '[:upper:]' '[:lower:]'
}

# Usage: sudo dotpi audio_device_select --model <model> [--config <config_file_path>]
# if --config is not provided, it will use the system default config file
dotpi_audio_device_select() (
  # sub-shell to keep everything local (functions and variables)

  _dotpi_command="$(basename -- "${FUNCNAME[0]:-"$0"}")"
  _dotpi_usage() {
    echo "Usage: ${_dotpi_command} --model <model> [--config <config_file_path>]"
  }

  # Initialize all the option variables.
  # This ensures we are not contaminated by variables from the environment.
  model=
  config_file=

  if ! _dotpi_audio_device_get_options "${@}" ; then
    return $?
  fi

  if [ -z "$model" ] ; then
    _dotpi_usage
    dotpi_echo_error "missing model option"
    return 1
  fi

  if [ -z "$config_file" ] ; then
    config_path="$(dotpi_system_get_bootfs_path)"
    if [ -z "$config_path" ] ; then
      dotpi_echo_error "Unable to get default system path for config file"
      _dotpi_usage
      return 1
    fi
    config_filename='config.txt'
    config_file="${config_path}/${config_filename}"
    dotpi_echo_warning "Using default config file ${config_file}"
  fi


  if ! [ -w "$config_file" ] ; then
    dotpi_echo_error "Unable to access config file ${config_file} for writing"
    return 1
  fi

  # lowercase everything
  model_normalised="$(dotpi_audio_device_model_normalise "$model")"

  case "$model_normalised" in

    ######## Generic devices

    'default')
      dotpi_echo_warning "Not installing a specific audio device, keeping defaults"
      ;;

    'none')
      _dotpi_audio_device_disable_all
      ;;

    'headphones')
      _dotpi_audio_device_select_headphones
      ;;

    'bluetooth')
      dotpi_echo_info "Installing generic bluetooth device"
      _dotpi_audio_device_select_bluetooth
      ;;

    ######## Specific devices

    # Raspberry
    # Cf. https://www.raspberrypi.com/documentation/accessories/audio.html#configuration

    'raspberry pi dac pro'|'iqaudio dac pro')
      dtoverlay=rpi-dacpro
      _dotpi_audio_device_select_raspberry_pi
      ;;

    'raspberry pi dac+'|'iqaudio dac+')
      dtoverlay='rpi-dacplus,auto_mute_amp'
      _dotpi_audio_device_select_raspberry_pi
      ;;

    'raspberry pi digiamp+'|'iqaudio digiamp+')
      dtoverlay='rpi-digiampplus,auto_mute_amp'
      _dotpi_audio_device_select_raspberry_pi
      ;;

    'raspberry pi codec zero'|'iqaudio codec zero')
      dtoverlay=rpi-codeczero
      _dotpi_audio_device_select_raspberry_pi
      ;;

    # HiFiBerry
    # Cf. https://www.hifiberry.com/docs/software/configuring-linux-3-18-x/

    'hifiberry dac for raspberry pi 1'|'hifiberry dac+ light'|'hifiberry dac zero'|'hifiberry miniamp'|'hifiberry beocreate'|'hifiberry dac+ dsp'|'hifiberry dac+ rtc')
      dtoverlay=hifiberry-dac
      _dotpi_audio_device_select_hifiberry
      ;;

    'hifiberry dac+ standard'|'hifiberry pro')
      dtoverlay=hifiberry-dacplus-std
      _dotpi_audio_device_select_hifiberry
      ;;

    'hifiberry dac2 hd')
      dtoverlay=hifiberry-dacplushd
      _dotpi_audio_device_select_hifiberry
      ;;

    'hifiberry dac+ adc')
      dtoverlay=hifiberry-dacplusadc
      _dotpi_audio_device_select_hifiberry
      ;;

    'hifiberry dac+ adc pro')
      dtoverlay=hifiberry-dacplusadcpro
      _dotpi_audio_device_select_hifiberry
      ;;

    'hifiberry digi+')
      dtoverlay=hifiberry-digi
      _dotpi_audio_device_select_hifiberry
      ;;

    'hifiberry digi+ pro')
      dtoverlay=hifiberry-digi-pro
      _dotpi_audio_device_select_hifiberry
      ;;

    'hifiberry amp+')
      dtoverlay=hifiberry-amp
      _dotpi_audio_device_select_hifiberry
      ;;

    'hifiberry amp3')
      dtoverlay=hifiberry-amp3
      _dotpi_audio_device_select_hifiberry
    ;;

    'hifiberry amp2'|'hifiberry amp4')
      dtoverlay=hifiberry-dacplus
      _dotpi_audio_device_select_hifiberry
      ;;

    'hifiberry amp4 pro')
      dtoverlay=hifiberry-amp4pro
      _dotpi_audio_device_select_hifiberry
      ;;

    'raspiaudio mic+ v1' | 'raspiaudio mic+ v2')
      dtoverlay=googlevoicehat-soundcard
      _dotpi_audio_device_select_raspiaudio
      ;;

    'raspiaudio mic+ v3')
      # driver in kernel
      dtoverlay=''
      _dotpi_audio_device_select_raspiaudio
      ;;


    # Raspiaudio ULTRA (WM8960 codec, driver in kernel)
    # Cf. https://forum.raspiaudio.com/t/ultra-installation-guide/21
    'raspiaudio ultra')
      dtoverlay='wm8960-soundcard'
      _dotpi_audio_device_select_raspiaudio
      ;;

    ####### Ultimate Ears (UE)

    'ue boom 2'|'ue boom 3'|'ue megaboom 2'|'ue megaboom 3')
      _dotpi_audio_device_select_bluetooth
      ;;


    ########### Unknown device

    *) # other
      _dotpi_usage
      dotpi_echo_error "Unknown audio device model: ${model}"
      return 1
      ;;

  esac

  # use xargs to unquote value
  model_project="$(dotpi_configuration_read \
                     --file "${DOTPI_ROOT}/etc/dotpi_environment_project.bash" \
                     --key dotpi_audio_device \
                     | xargs)"


  if [[ "$model_normalised" == "$(dotpi_audio_device_model_normalise "$model_project")" ]] ; then
    # no need to update environment
    return 0;
  fi


  # comment setting in project
  dotpi_configuration_comment --file "${DOTPI_ROOT}/etc/dotpi_environment_project.bash" \
    --key dotpi_audio_device

  # escape double-quote for now, to quote when writing later
  model_value="$(echo "$model" | dotpi_sed 's/"/\\"/g')"

  # write changed setting in instance
  # be sure to quote value
  dotpi_configuration_write --file "${DOTPI_ROOT}/etc/dotpi_environment_instance.bash" \
    --key dotpi_audio_device \
    --value \""${model_value}"\"

  source "${DOTPI_ROOT}/etc/dotpi_environment_instance.bash"

  # test for a running dotpi system
  if [[ -z "$dotpi_filesystem_only" ]] ; then
    dotpi_echo_warning "To finalise the audio device selection, please reboot and run 'dotpi audio_device_init'"
  fi
)

_dotpi_audio_device_disable_all() (

  dotpi_echo_info "Disabling all audio devices"

  _dotpi_audio_device_disable_headphones
  _dotpi_audio_device_disable_hdmi
  _dotpi_audio_device_disable_raspberry_pi
  _dotpi_audio_device_disable_hifiberry
  _dotpi_audio_device_disable_raspiaudio
)

_dotpi_audio_device_select_headphones() (
  _dotpi_audio_device_disable_all
  dotpi_echo_info "Installing Headphones (default) audio device"

  # un-comment  dtparam=audio as it must be set first
  # (setting at the end the the file fails)
  pattern="$(dotpi_configuration_get_pattern --prefix "# dtparam=audio")"
  perl -pe "s/${pattern}/"'dtparam=audio=on/' -i -- "$config_file"
)

_dotpi_audio_device_select_bluetooth() (
  _dotpi_audio_device_disable_all
  dotpi_echo_info "Enabling Bluetooth"
)

_dotpi_audio_device_select_raspberry_pi() (
  _dotpi_audio_device_disable_all
  dotpi_echo_info "Configuring Raspberry Pi audio device '${model}'"

  mkdir -p "$(dirname -- "$config_file")"
  cat >> "$config_file" << EOF

# dotpi: overlay for audio device '${model}'
dtoverlay=${dtoverlay}

EOF
)


_dotpi_audio_device_select_hifiberry() (
  _dotpi_audio_device_disable_all
  dotpi_echo_info "Configuring HiFiBerry audio device '${model}'"

  mkdir -p "$(dirname -- "$config_file")"
  cat >> "$config_file" << EOF

# dotpi: overlay for audio device '${model}'
dtoverlay=${dtoverlay}

EOF
)

_dotpi_audio_device_select_raspiaudio() (
  _dotpi_audio_device_disable_all
  dotpi_echo_info "Configuring Raspiaudio device '${model}'"

  if [[ "$dtoverlay" == "" ]] ; then
    return 0
  fi

  mkdir -p "$(dirname -- "$config_file")"
  cat >> "$config_file" << EOF

# dotpi: overlay for audio device '${model}'
dtoverlay=${dtoverlay}

EOF
)

_dotpi_audio_device_disable_headphones() (
  dotpi_echo_info "Disabling headphones"
  # disable internal audio device
  dotpi_configuration_comment --file "$config_file" --key 'dtparam=audio'
)

_dotpi_audio_device_disable_hdmi() (
  dotpi_echo_info "Disabling HDMI audio"
  # disable HDMI audio

  # new systems
  pattern="$(dotpi_configuration_get_pattern --prefix "dtoverlay=vc4-kms-v3d")"
  perl -pe "s/${pattern}/"'${1}${2},noaudio/' -i -- "$config_file"

  # old systems
  pattern="$(dotpi_configuration_get_pattern --prefix "dtoverlay=vc4-fkms-v3d")"
  perl -pe "s/${pattern}/"'${1}${2},audio=off/' -i -- "$config_file"
)

_dotpi_audio_device_disable_raspberry_pi() (
  dotpi_echo_info "Disabling Raspberry Pi audio"

  # disable hifiberry
  pattern="$(dotpi_configuration_get_pattern --prefix "dtoverlay=rpi-")"
  perl -pe "s/${pattern}/"'${1}# ${2}${3}/' -i -- "$config_file"
)

_dotpi_audio_device_disable_hifiberry() (
  dotpi_echo_info "Disabling HiFiBerry audio"

  # disable hifiberry
  pattern="$(dotpi_configuration_get_pattern --prefix "dtoverlay=hifiberry-")"
  perl -pe "s/${pattern}/"'${1}# ${2}${3}/' -i -- "$config_file"
)

_dotpi_audio_device_disable_raspiaudio() (
  dotpi_echo_info "Disabling Raspiaudio"

  # disable Mic+ (googlevoicehat) and ULTRA (wm8960)
  for overlay in googlevoicehat-soundcard wm8960-soundcard ; do
    pattern="$(dotpi_configuration_get_pattern --prefix "dtoverlay=${overlay}")"
    perl -pe "s/${pattern}/"'${1}# ${2}${3}/' -i -- "$config_file"
  done
)

_dotpi_audio_device_volume_set_alsa() (
  amixer -D sysdefault -- sset "$control" "$volume"

  if [[ "$volume" ==  "$dotpi_audio_volume" ]] ; then
    # no change to write
    return 0
  fi

  # comment setting in project
  dotpi_configuration_comment --file "${DOTPI_ROOT}/etc/dotpi_environment_project.bash" \
                              --key dotpi_audio_volume

  # escape double-quote for now, to quote when writing later
  model_value="$(echo "$model" | dotpi_sed 's/"/\\"/g')"

  # write changed setting in instance
  dotpi_configuration_write --file "${DOTPI_ROOT}/etc/dotpi_environment_instance.bash" \
    --key dotpi_audio_volume \
    --value "$volume"
)

dotpi_audio_device_wait() (
  # wait for wireplumber default sink to be available
  (( i_max = 10 ))
  (( i = 0 ))
  # wait for the default audio sink that is not dummy (auto_null)
  while ! wpctl inspect @DEFAULT_AUDIO_SINK@ > /dev/null 2>&1 \
      || wpctl inspect @DEFAULT_AUDIO_SINK@ 2> /dev/null | grep 'node.name = "auto_null"' > /dev/null 2>&1 \
      ; do
    sleep 1
    (( i++ ))
    if (( i > i_max )) ; then
      dotpi echo_error "Error while waiting for wireplumber default sink to be available"
      return 1
    fi
  done
)

dotpi_audio_device_init() (

  if [[ -z "$dotpi_audio_device" ]] ; then
    dotpi_echo_warning "dotpi_audio_device not set, keeping default audio device"
    return 0
  fi

  model_normalised="$(dotpi_audio_device_model_normalise "$dotpi_audio_device")"

  # hardware
    case "$model_normalised" in
      'raspberry pi codec zero'|'iqaudio codec zero')

      usr_repository="raspberrypi/Pi-Codec"
      usr_directory="${DOTPI_ROOT}/usr/${usr_repository}"

      # clone once to be able to init offline
      if ! [[ -d "${usr_directory}" ]] ; then
        sudo mkdir -p "${usr_directory}"
        sudo git clone "https://github.com/${usr_repository}.git" "${usr_directory}" || {
          dotpi_echo_error "Unable to clone repository ${usr_repository}"
          return 1
        }
      fi

      alsactl restore \
      --file "${usr_directory}/Codec_Zero_StereoMIC_record_and_HP_playback.state" \
      hw:0
      ;;

    'raspiaudio ultra')

      usr_repository="RASPIAUDIO/ULTRA"
      usr_directory="${DOTPI_ROOT}/usr/${usr_repository}"

      # clone once to be able to init offline
      if ! [[ -d "${usr_directory}" ]] ; then
        sudo mkdir -p "${usr_directory}"
        sudo git clone "https://github.com/${usr_repository}.git" "${usr_directory}" || {
          dotpi_echo_error "Unable to clone repository ${usr_repository}"
          return 1
        }
      fi

      # routes DAC to headphones and speakers, onboard mics to ADC
      alsactl restore \
      --file "${usr_directory}/headphones.alsa" \
      hw:0
      ;;
  esac

  # alsa
  case "$model_normalised" in

    'headphones')
    # 'PCM' control is aliased to default master
    # no need for concurrent control
    ;;

    'raspberry pi dac pro'|'iqaudio dac pro' \
    | 'raspberry pi dac+'|'iqaudio dac+' \
    | 'raspberry pi digiamp+'|'iqaudio digiamp+' \
    | 'raspberry pi codec zero'|'iqaudio codec zero')

      amixer -D sysdefault sset -- 'Headphone' 'on'
      amixer -D sysdefault sset -- 'Headphone' '0dB'

      amixer -D sysdefault sset -- 'Lineout' 'on'
      amixer -D sysdefault sset -- 'Lineout' '0dB'
    ;;

    'hifiberry dac+ dsp'|'hifiberry dac+ rtc'|'hifiberry dac+ standard'|'hifiberry amp2'|'hifiberry dac+ adc'|'hifiberry dac+ adc pro'|'hifiberry amp3')
      control='Digital'
      amixer -D sysdefault sset -- "$control" 'on'
      amixer -D sysdefault sset -- "$control" '0dB'
      ;;

    'hifiberry dac2 hd')
      control='DAC'
      amixer -D sysdefault sset -- "$control" 'on'
      amixer -D sysdefault sset -- "$control" '0dB'
      ;;

    'hifiberry amp+'|'hifiberry amp4'|'hifiberry amp4 pro')
      control='Master'
      amixer -D sysdefault sset -- "$control" 'on'
      amixer -D sysdefault sset -- "$control" '0dB'
      ;;

  esac


  dotpi_audio_device_volume_init
)

# set and store volume for the current audio device
dotpi_audio_device_volume_set() (

  # Master volume is handled by pipewire, and pipewire requires a regular user session.
  if [[ "$USER" == "root" ]]; then
    # drop sudo privileges
    dotpi_regular_user_run dotpi audio_device_volume_set "$@"
    return $?
  fi

  volume="$1"

  if [[ -z "$volume" ]] ; then
    dotpi_echo_error "Missing volume argument"
    return 1
  fi

  if [[ ! "$volume" =~ %$ ]] ; then
    dotpi_echo_error "Volume argument must be a percentage (e.g. '40%')"
    return 1
  fi

  if ! dotpi_audio_device_wait ; then
    dotpi_echo_error "Error while waiting for audio device to be available"
    return 2
  fi

  wpctl set-volume @DEFAULT_AUDIO_SINK@ "$volume" || {
    error_code=$?
    dotpi_echo_error "Unable to set volume to ${volume}"
    return "$error_code"
  }

  if [[ "$volume" ==  "$dotpi_audio_volume" ]] ; then
    # no change to write
    return 0
  fi

  # comment setting in project
  sudo dotpi configuration_comment --file "${DOTPI_ROOT}/etc/dotpi_environment_project.bash" \
                              --key dotpi_audio_volume

  # escape double-quote for now, to quote when writing later
  model_value="$(echo "$model" | dotpi_sed 's/"/\\"/g')"

  # write changed setting in instance
  sudo dotpi configuration_write --file "${DOTPI_ROOT}/etc/dotpi_environment_instance.bash" \
    --key dotpi_audio_volume \
    --value "$volume"
)

# restore volume for the current audio device
dotpi_audio_device_volume_init() (
  volume="$dotpi_audio_volume"

  if [[ -z "$volume" ]] ; then
    dotpi_echo_warning "dotpi_audio_volume not set, keeping default volume"
    return 0
  fi

  dotpi_audio_device_volume_set "$volume"
)


