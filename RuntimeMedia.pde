import processing.video.*;
import javax.sound.sampled.AudioFormat;
import javax.sound.sampled.AudioSystem;
import javax.sound.sampled.SourceDataLine;

Movie introMovie;
boolean introEnglishFallback=false;
String introLoadedSource="";
PImage[] introStory = new PImage[5];
boolean introUsesMovie = false;
boolean introMovieAttempted = false;
boolean introMediaActive = false;
boolean introFrameSeen = false;
int introLastProgressAt;
float introLastPosition = -1;
final int STORY_PAGE_MS = 3800;
GentleAudio gentleAudio;
HashMap<Movie,org.freedesktop.gstreamer.Element> movieVolumeFilters=new HashMap<Movie,org.freedesktop.gstreamer.Element>();
float lastMovieMusicVolume=Float.NaN;
void configureMovieAudio(Movie movie){
  if(movie==null||movieVolumeFilters.containsKey(movie))return;
  org.freedesktop.gstreamer.Element volume=org.freedesktop.gstreamer.ElementFactory.make("volume","catatoullie-volume-"+System.identityHashCode(movie));
  try{
    volume.set("volume",(double)constrain(musicVolume,0,1));
    movie.playbin.set("audio-filter",volume);movieVolumeFilters.put(movie,volume);
  }catch(Throwable unavailable){volume.dispose();throw new RuntimeException("Movie audio filter unavailable",unavailable);}
}
void updateMovieMusicVolume(){
  if(lastMovieMusicVolume==musicVolume)return;
  lastMovieMusicVolume=musicVolume;
  for(org.freedesktop.gstreamer.Element filter:movieVolumeFilters.values())filter.set("volume",(double)constrain(musicVolume,0,1));
}

void initMedia() {
  for (int i = 0; i < introStory.length; i++) {
    java.io.File storyFile = new java.io.File(dataPath("INTRO/story-" + (i + 1) + ".png"));
    if (storyFile.isFile()) introStory[i] = loadImage(storyFile.getAbsolutePath());
  }
  gentleAudio = new GentleAudio();
  registerMethod("dispose", gentleAudio);
  gentleAudio.start();
  updateMusic();
}

void startIntroMedia() {
  if(introMediaActive)stopIntroMedia();
  introStarted = millis();
  introLastProgressAt = introStarted;
  introLastPosition = -1;
  introFrameSeen = false;
  introMediaActive = true;
  introUsesMovie = false;
  if (!introMovieAttempted) {
    introMovieAttempted = true;
    try {
      String source=introSource();
      if(source.length()>0){introLoadedSource=source;introMovie=new Movie(this,source);configureMovieAudio(introMovie);}
    }
    catch (Throwable unavailableVideo) {
      println("The intro is using the illustrated story (video decoder unavailable).");
      Movie failed=introMovie;introMovie=null;disposeMovie(failed);
    }
  }
  if (introMovie != null) {
    try {
      introMovie.play();
      introUsesMovie = true;
    }
    catch (Throwable unavailableVideo) {
      useIllustratedIntro();
    }
  }
  // Library initialization can take a moment; start the clock after it completes.
  introStarted = millis();
  introLastProgressAt = introStarted;
  updateMusic();
}

String introSource(){
  JSONObject sources=null;
  try{sources=loadJSONObject(dataPath("cutscenes.json"));}catch(Exception unavailable){}
  if(sources==null)sources=new JSONObject();
  String preferred=sources.getString(languageCodes[language],"");
  introEnglishFallback=false;
  if(playableSource(preferred))return preferred;
  String english=sources.getString("en","cutscene1-english.mp4");
  introEnglishFallback=language!=0;
  return playableSource(english)?english:"";
}
boolean playableSource(String source){
  return source.length()>0&&(source.startsWith("https://")||new java.io.File(dataPath(source)).isFile());
}
void resetIntroLanguage(){
  Movie previous=introMovie;introMovie=null;disposeMovie(previous);
  introMovie=null;introMovieAttempted=false;introLoadedSource="";introUsesMovie=false;introMediaActive=false;
}

void stopIntroMedia() {
  introMediaActive = false;
  if (introMovie != null) {
    // Some Windows video sinks share the process audio-session volume with Java Sound.
    // Stop the movie without setting its volume to zero, which can mute every game sound.
    try { introMovie.stop(); }
    catch (Throwable unavailableVideo) { /* The story fallback needs no decoder. */ }
  }
  introUsesMovie = false;
  updateMusic();
}

void useIllustratedIntro() {
  if (introMovie != null) {
    try { introMovie.stop(); }
    catch (Throwable unavailableVideo) { }
  }
  introUsesMovie = false;
  introStarted = millis();
  updateMusic();
}

void movieEvent(Movie movie) {
  if(movie!=introMovie&&movie!=endingMovie)return;
  try { movie.read(); }
  catch (Throwable unavailableVideo) { /* The draw-loop watchdog switches to the story. */ }
}

void updateIntroMedia() {
  if (!introMediaActive || screen != CUTSCENE) return;
  if (introUsesMovie && introMovie != null) {
    try {
      float position = introMovie.time();
      float duration = introMovie.duration();
      if (position > introLastPosition + 0.04f) {
        introLastPosition = position;
        introLastProgressAt = millis();
      }
      if (introMovie.width > 1 && introMovie.height > 1) introFrameSeen = true;
      if (introFrameSeen && duration > 0 && position >= duration - 0.12f) {
        finishCutscene();
        return;
      }
      if (millis() - introLastProgressAt > 7000 ||
          (!introFrameSeen && millis() - introStarted > 7000)) useIllustratedIntro();
    }
    catch (Throwable unavailableVideo) { useIllustratedIntro(); }
  }
  if (!introUsesMovie && millis() - introStarted >= introStory.length * STORY_PAGE_MS) {
    finishCutscene();
  }
}

void drawIntroMedia() {
  background(18, 17, 32);
  PImage frame = null;
  if (introUsesMovie && introFrameSeen && introMovie != null) frame = introMovie;
  else {
    int page = constrain((millis() - introStarted) / STORY_PAGE_MS, 0, introStory.length - 1);
    frame = introStory[page];
  }
  if (frame != null && frame.width > 0) {
    float fit = min(GAME_WIDTH / (float)frame.width, GAME_HEIGHT / (float)frame.height);
    float w = frame.width * fit, h = frame.height * fit;
    pushStyle();
    imageMode(CORNER);
    noTint();
    image(frame, (GAME_WIDTH - w) / 2, (GAME_HEIGHT - h) / 2, w, h);
    popStyle();
  }
}

void updateMusic() {
  updateMovieMusicVolume();
  updateKitchenMusic();
  updateMealMusic();
  if (gentleAudio != null) {
    gentleAudio.gain = constrain(musicVolume, 0, 1);
    gentleAudio.effectsGain=constrain(sfxVolume,0,1);
    gentleAudio.scavenging = screen==LEVEL_SELECT||screen==GAME||screen==CONGRATS||screen==LOADING||screen==FOLDER||screen==OPEN_FOLDER||screen==PAPERS||screen==TIME_UP;
    gentleAudio.playMelody = !((screen == CUTSCENE && introUsesMovie)||(screen==ENDING_MOVIE&&!endingUnavailable)||kitchenAudioActive());
  }
}

void playUiSound() {
  if (gentleAudio != null) gentleAudio.clickRemaining = 1400;
}

// A small original, looping melody. A short buffer and volatile gain make the
// options slider audible immediately, including a true zero-volume setting.
public class GentleAudio implements Runnable {
  volatile boolean running = true;
  volatile boolean playMelody = true;
  volatile boolean scavenging = false;
  volatile short[] mealPcm;
  volatile boolean mealMusicSelected=false,mealMusicPaused=false;
  int mealSamplePosition=0;
  final int[] alleyMelody = {57,0,60,64,62,0,60,0,55,0,59,62,60,0,59,0,53,0,57,60,59,0,57,0,52,0,56,59,57,0,0,0};
  final int[] alleyBass = {45,45,43,43,41,41,40,40};
  volatile float gain = 0;
  volatile float effectsGain=.7f;
  volatile int clickRemaining = 0;
  volatile int meowRemaining=0,actionRemaining=0;
  volatile boolean chopSound=false;
  SourceDataLine line;
  final int sampleRate = 22050;
  final int noteSamples = 6615;
  final int[] melody = {
    72, 76, 79, 76, 74, 77, 81, 77,
    71, 74, 79, 74, 72, 76, 79, 0,
    69, 72, 76, 72, 67, 71, 74, 71,
    65, 69, 72, 69, 67, 71, 74, 0
  };
  final int[] bass = {48, 50, 43, 48, 45, 43, 41, 43};
  final double[] pitchFrequencies=new double[128];
  // Short synthesized effect voices. The sketch thread only enqueues requests;
  // the audio thread owns every voice slot, so no voice is mutated mid-sample.
  final java.util.concurrent.ConcurrentLinkedQueue<int[]> pendingSfx=new java.util.concurrent.ConcurrentLinkedQueue<int[]>();
  static final int VOICES=8;
  final int[] voiceType=new int[VOICES],voiceAge=new int[VOICES],voiceLength=new int[VOICES],voiceParam=new int[VOICES],voiceNoise=new int[VOICES];
  final double[] voiceFilter=new double[VOICES];

  GentleAudio(){for(int pitch=0;pitch<pitchFrequencies.length;pitch++)pitchFrequencies[pitch]=440*Math.pow(2,(pitch-69)/12.0);}

  void trigger(int type,int param){if(type>0&&pendingSfx.size()<16)pendingSfx.offer(new int[]{type,param});}
  int sfxLength(int type){
    double seconds=type==SFX_PICKUP?.09:type==SFX_DROP?.34:type==SFX_COLLECT?.46:type==SFX_WRONG?.24:type==SFX_THUD?.16:type==SFX_STAR?.62:type==SFX_TICK?.05:type==SFX_WIN?1.05:type==SFX_POP?.07:type==SFX_CHOMP?.12:.1;
    return (int)(seconds*sampleRate);
  }
  void startVoice(int type,int param){
    int slot=0,oldest=-1;
    for(int i=0;i<VOICES;i++){
      if(voiceAge[i]>=voiceLength[i]){slot=i;oldest=-2;break;}
      if(voiceAge[i]>oldest){oldest=voiceAge[i];slot=i;}
    }
    voiceType[slot]=type;voiceParam[slot]=param;voiceAge[slot]=0;voiceLength[slot]=sfxLength(type);voiceNoise[slot]=0x2545F491^(type*977+param*131);voiceFilter[slot]=0;
  }
  double note(double midi,double t){return Math.sin(2*Math.PI*440*Math.pow(2,(midi-69)/12.0)*t);}
  double voiceSample(int i){
    int type=voiceType[i];double t=voiceAge[i]/(double)sampleRate,length=voiceLength[i]/(double)sampleRate,u=t/length;int param=voiceParam[i];
    if(type==SFX_PICKUP){double f=520*Math.pow(2,param/12.0)*(1+.7*u);return Math.sin(2*Math.PI*f*t)*(1-u)*(1-u)*.11;}
    if(type==SFX_DROP){double m=t<.075?76+param:83+param,local=t<.075?t:t-.075;return (note(m,local)+.3*note(m+12,local))*Math.exp(-local*10)*Math.min(1,local/.004)*.1;}
    if(type==SFX_COLLECT){int step=(int)Math.min(3,t/.06);int[] arp={72,76,79,84};double local=t-step*.06;double m=arp[step]+Math.min(param,7);return (note(m,local)+.25*note(m+12,local))*Math.exp(-local*(step==3?6:14))*Math.min(1,local/.003)*.095;}
    if(type==SFX_WRONG){double f=180-70*u;double a=Math.tanh(3*Math.sin(2*Math.PI*f*t))+.6*Math.tanh(3*Math.sin(2*Math.PI*f*1.06*t));return a*(1-u)*Math.min(1,t/.005)*.07;}
    if(type==SFX_THUD){voiceNoise[i]=voiceNoise[i]*1103515245+12345;double noise=((voiceNoise[i]>>>16)&0x7fff)/16384.0-1;voiceFilter[i]+=(noise-voiceFilter[i])*.12;double f=60+110*Math.exp(-t*22);return (Math.sin(2*Math.PI*f*t)*.22+voiceFilter[i]*.35)*Math.exp(-t*24);}
    if(type==SFX_STAR){double m=84+param*4;return (note(m,t)+.35*Math.sin(2*Math.PI*440*Math.pow(2,(m-69)/12.0)*2.76*t))*Math.exp(-t*6.5)*Math.min(1,t/.003)*.085;}
    if(type==SFX_TICK){return (Math.sin(2*Math.PI*1750*t)+.5*Math.sin(2*Math.PI*900*t))*Math.exp(-t*95)*(param>0?.13:.08);}
    if(type==SFX_WIN){int step=(int)Math.min(4,t/.11);int[] fan={67,72,76,79,84};double local=t-step*.11;double env=Math.exp(-local*(step==4?3.2:9))*Math.min(1,local/.004);double m=fan[step];return (note(m,local)+.3*note(m+12,local)+.15*note(m-12,local))*env*.09;}
    if(type==SFX_POP){double f=300+1900*u;return Math.sin(2*Math.PI*f*t)*Math.sin(Math.PI*u)*.07;}
    if(type==SFX_CHOMP){voiceNoise[i]=voiceNoise[i]*1103515245+12345;double noise=((voiceNoise[i]>>>16)&0x7fff)/16384.0-1;voiceFilter[i]+=(noise-voiceFilter[i])*.3;double gate=(t<.045||t>.07)?1:0;return voiceFilter[i]*gate*Math.exp(-t*18)*.28;}
    return 0;
  }

  void start() {
    Thread worker = new Thread(this, "Catatoullie music");
    worker.setDaemon(true);
    worker.start();
  }

  public void run() {
    try {
      AudioFormat format = new AudioFormat(sampleRate, 16, 1, true, false);
      line = AudioSystem.getSourceDataLine(format);
      AudioLine.prepare(line, format, 4096);
      line.start();
      byte[] samples = new byte[1024];
      long clock = 0;
      while (running) {
        for (int i = 0; i < samples.length / 2; i++, clock++) {
          int sample = renderSample(clock);
          samples[i * 2] = (byte)sample;
          samples[i * 2 + 1] = (byte)(sample >> 8);
        }
        line.write(samples, 0, samples.length);
      }
    }
    catch (Exception unavailableAudio) {
      // Audio devices are optional; the game remains fully playable without one.
    }
    finally {
      if (line != null) { line.stop(); line.close(); }
    }
  }

  int renderSample(long clock) {
          double tone = 0;
          short[] mealSamples=mealPcm;
          if(mealMusicSelected&&mealSamples!=null){
            if(!mealMusicPaused){
              tone=mealSamples[mealSamplePosition]/32768.0;
              mealSamplePosition=(mealSamplePosition+1)%mealSamples.length;
            }
          }else{
            mealSamplePosition=0;
          if (playMelody) {
          int note = (int)((clock / noteSamples) % melody.length);
          double seconds = (clock % noteSamples) / (double)sampleRate;
          double envelope = Math.min(1, seconds / 0.008) * Math.exp(-seconds * 10);

            int pitch=scavenging?alleyMelody[note]:melody[note];
            if (pitch > 0) {
              double frequency = pitchFrequencies[pitch];
              tone = Math.sin(2 * Math.PI * frequency * seconds) * envelope * 0.095;
              tone += Math.sin(4 * Math.PI * frequency * seconds) * envelope * 0.018;
            }
            double bassFrequency = pitchFrequencies[scavenging?alleyBass[note / 4]:bass[note / 4]];
            double bassTime = (clock % (noteSamples * 4)) / (double)sampleRate;
            double bassEnvelope = Math.min(1, bassTime / 0.025) * Math.exp(-bassTime * 2.7);
            tone += Math.sin(2 * Math.PI * bassFrequency * bassTime) * bassEnvelope * 0.04;
          }
          }
          // Music gain never mutes interaction feedback.
          tone *= gain;
          double music=tone;tone=0;
          int[] request;
          while((request=pendingSfx.poll())!=null)startVoice(request[0],request[1]);
          for(int v=0;v<VOICES;v++)if(voiceAge[v]<voiceLength[v]){tone+=voiceSample(v);voiceAge[v]++;}
          int remaining = clickRemaining;
          if (remaining > 0) {
            double clickTime = (1400 - remaining) / (double)sampleRate;
            tone += Math.sin(2 * Math.PI * 880 * clickTime) * (remaining / 1400.0) * 0.1;
            clickRemaining = remaining - 1;
          }
          int meow=meowRemaining;
          if(meow>0){
            double t=(13230-meow)/(double)sampleRate;
            double f=420+240*Math.sin(Math.PI*t/.6);
            double env=Math.sin(Math.PI*t/.6);
            tone+=(Math.sin(2*Math.PI*f*t)+.3*Math.sin(4*Math.PI*f*t))*.13*env;
            meowRemaining=meow-1;
          }
          int action=actionRemaining;
          if(action>0){
            double t=(3300-action)/(double)sampleRate;
            tone+=(chopSound?Math.sin(t*2300)*Math.exp(-t*60):Math.sin(2*Math.PI*(650-1800*t)*t)*Math.exp(-t*23))*.17;
            actionRemaining=action-1;
          }
          return (int)(Math.max(-1,Math.min(1,music+tone*effectsGain)) * 32767);
  }

  public void dispose() {
    running = false;
    if (line != null) { line.stop(); line.close(); }
  }
}

void playMeow(){if(gentleAudio!=null)gentleAudio.meowRemaining=13230;}
// Synthesized effect palette. Each is short, pitched to the game's melody key and
// scaled by the SOUND EFFECTS slider like every other interaction sound.
static final int SFX_PICKUP=1,SFX_DROP=2,SFX_COLLECT=3,SFX_WRONG=4,SFX_THUD=5,SFX_STAR=6,SFX_TICK=7,SFX_WIN=8,SFX_POP=9,SFX_CHOMP=10;
void playSfx(int type,int param){if(gentleAudio!=null)gentleAudio.trigger(type,param);}
void playCookingSound(boolean chop){if(gentleAudio!=null){gentleAudio.chopSound=chop;gentleAudio.actionRemaining=3300;}}
