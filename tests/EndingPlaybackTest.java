import processing.core.PApplet;
import processing.awt.PGraphicsJava2D;
import processing.video.Movie;
import java.nio.file.*;

/** Decodes and plays the real supplied MP4s through Processing Video, without a window. */
public class EndingPlaybackTest extends Catatoullie {
  volatile int decodedFrames=0;
  @Override public void updateMusic(){}
  @Override public String progressPath(){return Paths.get("tmp/video-check/intro-save.json").toAbsolutePath().toString();}
  @Override public void movieEvent(Movie movie){if(movie==endingMovie||movie==introMovie)decodedFrames++;super.movieEvent(movie);}
  public static void main(String[] args){try{runPlayback();}catch(Exception error){error.printStackTrace();System.exit(1);}}
  static void runPlayback()throws Exception {
    EndingPlaybackTest app=new EndingPlaybackTest();
    java.lang.reflect.Field path=PApplet.class.getDeclaredField("sketchPath");path.setAccessible(true);path.set(app,Paths.get("").toAbsolutePath().toString());
    app.width=1280;app.height=720;app.g=new PGraphicsJava2D();app.g.setParent(app);app.g.setPrimary(false);app.g.setSize(1280,720);
    app.model.restoreProgress(31);app.cooking.restore(31);app.musicVolume=0;
    for(int level=1;level<=2;level++){
      app.decodedFrames=0;app.startEndingMovie(level);Movie movie=app.endingMovie;
      if(movie==null)throw new AssertionError("Ending decoder did not start");
      if(!app.movieVolumeFilters.containsKey(movie)||((Number)app.movieVolumeFilters.get(movie).get("volume")).doubleValue()!=0)throw new AssertionError("Ending must use its own muted software volume");
      app.startEndingMovie(level);if(app.endingMovie!=movie)throw new AssertionError("Duplicate playback instance");
      long start=System.nanoTime();float furthest=0,duration=0;boolean saved=false;
      while((System.nanoTime()-start)/1000000000.0<17){
        Thread.sleep(80);float position=movie.time();duration=movie.duration();furthest=Math.max(furthest,position);
        if(app.decodedFrames>15&&!saved){movie.save("tmp/qa-kitchen/actual-ending-"+level+".png");saved=true;}
        app.advanceEndingPlayback(position,duration,movie.width>1&&movie.height>1);
        if(app.screen!=app.ENDING_MOVIE)break;
      }
      if(app.decodedFrames<100||furthest<9.8f||duration<9.9f||duration>10.2f)throw new AssertionError("Video "+level+" incomplete: frames="+app.decodedFrames+", time="+furthest+", duration="+duration);
      if(app.endingMovie!=null||app.screen!=(level==1?app.COOK_SELECT:app.LEVEL3_ENTRY))throw new AssertionError("Ending did not dispose and enter its destination");
      if(app.movieVolumeFilters.containsKey(movie))throw new AssertionError("Ending retained its audio filter");
      System.out.println("Ending "+level+" Movie playback passed: "+app.decodedFrames+" frames, "+duration+" s.");
      app.startEndingMovie(level);movie=app.endingMovie;
      if(movie==null)throw new AssertionError("Replay did not start");
      app.finishEndingMovie();if(app.endingMovie!=null||app.screen==app.ENDING_MOVIE)throw new AssertionError("Skip retained the decoder");
      app.movieEvent(movie); // Late callback from the disposed instance is ignored.
    }
    app.screen=app.MENU;app.decodedFrames=0;app.startMenuPlay();Movie intro=app.introMovie;
    if(intro==null||!app.introSeen||!app.introMediaActive)throw new AssertionError("Opening intro did not start and persist");
    if(!app.movieVolumeFilters.containsKey(intro))throw new AssertionError("Intro has no independent software audio filter");
    app.startCutscene(app.WORLD_SELECT);if(app.introMovie!=intro)throw new AssertionError("Duplicate intro decoder");
    long introStart=System.nanoTime();
    while(app.decodedFrames<20&&(System.nanoTime()-introStart)/1e9<8)Thread.sleep(80);
    if(app.decodedFrames<20||intro.time()<=0)throw new AssertionError("Opening intro did not decode live frames");
    intro.save("tmp/qa-kitchen/actual-intro.png");app.finishCutscene();
    if(app.introMediaActive||app.introUsesMovie)throw new AssertionError("Skipping intro retained playback");
    app.goMenu();app.startMenuPlay();
    if(app.screen!=app.WORLD_SELECT||app.introMediaActive)throw new AssertionError("Second PLAY restarted opening video");
    app.resetIntroLanguage();if(app.introMovie!=null)throw new AssertionError("Intro decoder disposal failed");
    if(!app.movieVolumeFilters.isEmpty())throw new AssertionError("Disposed movies retained audio filters");
    System.out.println("Opening intro decoded, skipped, suppressed on second PLAY and disposed.");
    // This decoder harness has no Processing surface/event loop. All Movies have
    // been disposed above; bypass Processing's GUI shutdown hook in this process.
    Files.writeString(Paths.get(System.getProperty("catatoullie.video.result","tmp/video-check/passed.txt")),"Both videos completed at native speed after frame decoding and Movie disposal.");
    Runtime.getRuntime().halt(0);
  }
}
