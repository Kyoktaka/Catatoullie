import processing.awt.PGraphicsJava2D;
import processing.core.*;
import java.nio.file.*;
import java.util.*;

/** Real input handlers and Java2D rendering, with isolated progress and a fixed clock. */
public class UiFixesTest {
  static class App extends Catatoullie {
    int clock=60000,introStarts=0;
    @Override public int millis(){return clock;}
    @Override public String progressPath(){return Paths.get("tmp/ui-fixes/save.json").toAbsolutePath().toString();}
    @Override public void startIntroMedia(){introStarts++;introMediaActive=true;}
    @Override public processing.video.Movie createEndingMovie(String source){return null;}
    @Override public void updateMusic(){}
  }
  static App app;
  static int checks;
  static Path out=Paths.get("tmp/ui-fixes");
  static void check(boolean ok,String message){checks++;if(!ok)throw new AssertionError(message);}
  static void press(int x,int y){app.mouseX=x;app.mouseY=y;app.mouseButton=PApplet.LEFT;app.mousePressed();}
  static void drag(int x,int y){app.mouseX=x;app.mouseY=y;app.mouseDragged();}
  static void release(int x,int y){app.mouseX=x;app.mouseY=y;app.mouseReleased();}
  static void click(int x,int y){press(x,y);release(x,y);}
  static void key(char key){app.key=key;app.keyPressed();}
  static void paint(String name,Runnable draw){
    app.g.beginDraw();app.textFont(app.uiFont);app.imageMode(PApplet.CORNER);app.rectMode(PApplet.CORNER);app.noTint();draw.run();app.g.endDraw();
    if(name!=null)app.g.save(out.resolve(name+".png").toString());
  }
  static void freshSearch(int mission){
    app.model.restoreProgress(31);app.beginMission(mission);app.model.beginSearch();app.screen=app.GAME;app.lastTick=app.clock;
  }
  static void pawTo(int x,int y){
    press(Math.round(app.pawX[0]),Math.round(app.pawY[0]));drag(x,y);release(x,y);
  }
  static void intro()throws Exception{
    app.screen=app.MENU;click(1100,465);
    check(app.introSeen&&app.introStarts==1&&app.screen==app.CUTSCENE,"Fresh PLAY triggers exactly one intro");
    click(1100,465);check(app.introStarts==1,"Repeated input cannot duplicate an active video");
    App reopened=new App();reopened.loadProgress();check(reopened.introSeen,"Trigger persists before the first cutscene finishes");
    app.goMenu();check(!app.introMediaActive,"Leaving intro stops its playback");
    click(1100,465);check(app.screen==app.WORLD_SELECT&&app.introStarts==1,"Second PLAY opens levels directly");
    click(220,300);check(app.screen==app.LEVEL_SELECT&&app.introStarts==1,"Level 1 PLAY does not repeat a seen intro");
    app.screen=app.WORLD_SELECT;click(240,599);check(app.screen==app.CUTSCENE&&app.introDestination==app.LEVEL_SELECT&&app.introStarts==2,"WATCH STORY replays the intro on request");
    key(' ');check(!app.introMediaActive&&app.screen==app.LEVEL_SELECT,"SPACE skips and releases intro playback");
    app.resetLevelProgress();check(!app.introSeen&&!app.level2Unlocked(),"Reset clears intro eligibility and progression");
    app.goMenu();click(1100,465);check(app.introSeen&&app.introStarts==3,"Reset enables intro once again");
    app.finishCutscene();app.goMenu();click(1100,465);check(app.screen==app.WORLD_SELECT&&app.introStarts==3,"Finished intro also remains consumed");
    Files.writeString(Paths.get(app.progressPath()),"{\"version\":6,\"completed\":31,\"cookingCompleted\":31,\"music\":0.2}");
    app.loadProgress();check(!app.introSeen&&app.cooking.progressMask()==31&&Math.abs(app.musicVolume-.2f)<.001,"Legacy save loads without deriving intro flag from completion");
    app.resetLevelProgress();
  }
  static void levels(){
    app.screen=app.WORLD_SELECT;
    check(app.worldPreview(0)!=null&&app.worldPreview(1)!=null&&app.worldPreview(2)!=null,"All level previews load even while locked");
    paint("levels-fresh",()->app.drawWorldSelect());
    for(int i=1;i<3;i++){
      int starts=app.introStarts;click(240+i*400,500);
      check(app.screen==app.WORLD_SELECT&&app.endingMovie==null&&app.introStarts==starts&&!app.toast.isEmpty(),"Locked PLAY gives feedback without starting story");
    }
    app.model.restoreProgress(31);check(app.worldLevelAvailable(1)&&!app.worldLevelAvailable(2),"Level 1 unlocks only Level 2");
    paint("levels-level2-open",()->app.drawWorldSelect());
    for(int mask:new int[]{0,1,3,7,15}){app.cooking.restore(mask);check(!app.worldLevelAvailable(2),"Level 3 waits for all five dishes");}
    app.cooking.restore(31);check(app.worldLevelAvailable(2),"All five dishes unlock Level 3");
    paint("levels-all-open",()->app.drawWorldSelect());
    click(1040,500);check(app.screen==app.ENDING_MOVIE&&app.endingLevel==2,"Unlocked Level 3 retains the correct transition");app.finishEndingMovie();
    app.screen=app.WORLD_SELECT;click(1040,500);check(app.screen==app.LEVEL3_ENTRY&&app.endingMovie==null,"Level 3 story plays only the first time");
    app.screen=app.WORLD_SELECT;click(1040,599);check(app.screen==app.ENDING_MOVIE&&app.endingLevel==2,"Level 3 WATCH STORY replays its story");app.finishEndingMovie();
    App reopened=new App();reopened.loadProgress();check(reopened.endingSeen[2],"Watched stories persist in the save");
    app.resetLevelProgress();check(!app.worldLevelAvailable(1)&&!app.worldLevelAvailable(2)&&!app.endingSeen[1]&&!app.endingSeen[2],"Reset restores both locks and the stories");
  }
  static void placement(){
    int[][] edges={{299,146},{993,146},{299,612},{993,612},{640,146},{640,612},{299,377},{993,377}};
    for(int mission=0;mission<5;mission++){
      freshSearch(mission);GameModel.Item top=app.model.top();int count=app.model.pile.size();
      pawTo(640,357);check(app.heldItem==top,"Only central stack top is grabbed");
      pawTo(120,300);check(app.heldItem==top&&app.model.pile.size()==count&&app.toastUntil>app.clock,"Invalid drop preserves stack and gives feedback");
      for(int[] edge:edges){
        pawTo(edge[0],edge[1]);int slot=top.id-mission*100;
        check(app.heldItem==null&&app.placedOrder.contains(top)&&app.model.pile.size()==count-1,"Edge placement removes stack top exactly once");
        float x=app.stagedX[slot],y=app.stagedY[slot];
        check(x-app.ingredientWidth(top)/2>=app.TRASH_LEFT-.01&&x+app.ingredientWidth(top)/2<=app.TRASH_RIGHT+.01&&y-app.ingredientHeight(top)/2>=app.TRASH_TOP-.01&&y+app.ingredientHeight(top)/2<=app.TRASH_BOTTOM+.01,"Full sprite remains inside bin");
        paint(mission==1?"bin-edge-"+edge[0]+"-"+edge[1]:null,()->app.drawGame());
        pawTo(Math.round(x),Math.round(y));check(app.heldItem==top,"Staged edge item remains retrievable");
      }
      app.resetPaws();
    }
  }
  static void checklist(){
    freshSearch(4);pawTo(640,357);GameModel.Item held=app.heldItem;
    int pile=app.model.pile.size(),time=app.model.remainingMs;
    click(220,177);check(app.checklistExpanded&&app.activePaw<0,"VIEW opens modal and releases drag capture");
    press(435,515);drag(1120,355);release(1120,355);
    check(app.heldItem==held&&app.model.pile.size()==pile&&app.model.collectedCount()==0,"Modal blocks dragging and click-through");
    app.clock+=1000;paint(null,()->app.draw());
    check(app.model.remainingMs==time-1000&&!app.paused,"Checklist keeps the mission timer running");
    click(900,75);check(!app.checklistExpanded&&app.heldItem==held,"CLOSE preserves held item and inventory");
    click(220,177);key(PApplet.ESC);check(!app.checklistExpanded&&!app.paused,"Escape closes checklist without pausing");
    app.resetPaws();
    for(int lang=0;lang<7;lang++){
      app.setLanguage(lang,false);app.g.beginDraw();
      for(int mission=0;mission<5;mission++){
        freshSearch(mission);app.textFont(app.paperFonts[lang]);
        for(String ingredient:GameModel.RECIPES[mission]){
          app.textFont(app.paperFonts[lang]);
          check(app.wrappedLines(ingredient,20,510).size()<=2,"Expanded translated ingredient fits two readable lines");
          app.textFont(app.uiFont);
          check(app.wrappedLines(ingredient,14,194).size()<=2,"Collapsed translated ingredient fits its row");
        }
        app.textFont(app.uiFont);
        app.checklistExpanded=true;app.drawGame();app.g.save(out.resolve("checklist-"+lang+"-"+mission+".png").toString());app.checklistExpanded=false;
        app.paperRead[0]=true;app.paperRead[1]=true;app.drawPapers();app.g.save(out.resolve("papers-"+lang+"-"+mission+".png").toString());
      }
      app.g.endDraw();
      check(lang==0||!app.tr("LUMPIA WRAPPED: 2 / 3").equals("LUMPIA WRAPPED: 2 / 3"),"Wrapping count translates");
    }
    app.setLanguage(0,false);app.checklistExpanded=false;
  }
  static void cookingText(){
    app.model.restoreProgress(31);app.cooking.restore(31);app.cooking.tutorialSeen=true;
    for(int lang=0;lang<7;lang++){
      app.setLanguage(lang,false);app.g.beginDraw();app.textFont(app.uiFont);
      for(int dish=0;dish<5;dish++){
        app.cooking.startDish(dish);
        for(CookingModel.CookingStep step:app.cooking.recipe)for(CookingModel.Action action:step.actions)
          check(app.wrappedLines(app.kitchenActionText(action),18,505).size()<=2,"Current cooking action fits two lines in every language");
      }
      app.g.endDraw();
      app.startCooking(1);app.advanceKitchenLoading(app.KITCHEN_LOADING_MS);paint("cooking-"+lang,()->app.drawKitchenGame());
      app.kitchenNote=true;paint("recipe-"+lang,()->app.drawKitchenGame());app.kitchenNote=false;
    }
    app.setLanguage(0,false);
  }
  static void cookingProgress(){
    app.model.restoreProgress(31);app.cooking.restore(31);app.cooking.tutorialSeen=true;
    for(int dish:new int[]{1,2}){
      app.startCooking(dish);app.advanceKitchenLoading(app.KITCHEN_LOADING_MS);
      int shown=-1;
      while(!app.cooking.complete()){
        if(app.cooking.dequeued.size()==2&&dish==2&&app.cooking.wrappedLumpia()!=shown){shown=app.cooking.wrappedLumpia();paint("lumpia-"+shown,()->app.drawKitchenGame());}
        CookingModel.Action a=app.cooking.action();
        if(a.mode==CookingModel.Mode.HEAT){check(app.cooking.startHeat(),"Cooking heat starts");app.cooking.tick(a.duration,false);}
        else {check(app.cooking.perform(a.source,a.target,true),"Cooking progression action accepted");if(app.cooking.choppingByHand()){while(app.cooking.choppingByHand())app.cooking.chop();}else if(a.mode==CookingModel.Mode.GESTURE)app.cooking.tick(a.duration,false);}
        if(dish==1&&app.cooking.panHotOil)paint("heated-pan",()->app.drawKitchenGame());
        if(dish==2&&app.cooking.wrappedLumpia()==3&&shown!=3){shown=3;paint("lumpia-3",()->app.drawKitchenGame());}
      }
    }
    app.startCooking(2);check(app.cooking.wrappedLumpia()==0&&!app.cooking.panHotOil,"Lumpia retry clears wrapping count and pan heat");
    freshSearch(1);paint("flour-and-cornstarch",()->{
      app.background(app.INK);app.ingredientArt(new GameModel.Item(102,"All-Purpose Flour",true),430,330,220);
      app.ingredientArt(new GameModel.Item(103,"Cornstarch",true),850,330,220);
      app.fittedLabel("All-Purpose Flour",430,490,24,360,app.CREAM);app.fittedLabel("Cornstarch",850,490,24,360,app.CREAM);
    });
  }
  static void gameplayFlow(){
    app.mouseX=211;app.mouseY=150;
    app.sensitivity=.5f;check(!app.sensitiveHit(100,100,100,100),"Low sensitivity narrows an object hit area");
    app.sensitivity=2;check(app.sensitiveHit(100,100,100,100),"High sensitivity expands an object hit area");
    app.sensitivity=1;check(!app.sensitiveHit(100,100,100,100),"Normal sensitivity preserves object bounds");
    app.model.restoreProgress(31);app.screen=app.LEVEL_SELECT;
    paint("animated-trash-cans",()->app.drawLevelSelect());
    check(app.trashBody!=null&&app.trashLid!=null,"Trash can animation reuses split sprite parts");
    app.trashLidOpen[2]=1;app.mouseX=643;app.mouseY=500;paint("animated-trash-open",()->app.drawLevelSelect());
    freshSearch(2);app.screen=app.CONGRATS;click(640,655);
    check(app.screen==app.LOADING&&app.model.missionIndex==2&&app.model.remainingMs==GameModel.LIMIT_MS,"Completed trash can can be retried");
    freshSearch(2);app.paused=true;click(640,345);
    check(app.screen==app.LOADING&&app.model.remainingMs==GameModel.LIMIT_MS,"Paused trash can restarts its current stage");
    freshSearch(2);click(1172,45);
    check(app.showHelp&&app.helpPage==0,"Tutorial opens during a search");
    for(int i=1;i<4;i++){click(930,568);check(app.helpPage==i,"Tutorial advances one page at a time");}
    click(930,568);check(!app.showHelp,"Tutorial closes after its last page");
    app.paused=true;app.sensitivity=1;click(803,625);
    check(Math.abs(app.sensitivity-1.1f)<.001,"Stage pause increases sensitivity immediately");
    click(478,625);check(Math.abs(app.sensitivity-1)<.001,"Stage pause decreases sensitivity immediately");
  }
  public static void main(String[] args)throws Exception{
    Files.createDirectories(out);app=new App();
    var path=PApplet.class.getDeclaredField("sketchPath");path.setAccessible(true);path.set(app,Paths.get("").toAbsolutePath().toString());
    app.width=1280;app.height=720;app.g=new PGraphicsJava2D();app.g.setParent(app);app.g.setPrimary(false);app.g.setSize(1280,720);
    app.loadAssets();app.g.beginDraw();app.initLanguages();app.g.endDraw();
    intro();levels();placement();checklist();cookingText();cookingProgress();gameplayFlow();
    System.out.println("UiFixesTest passed: "+checks+" checks; screenshots in "+out);
  }
}
