final int COOK_SELECT=14,COOK_TUTORIAL=15,COOK_GAME=16,COOK_SUCCESS=17,COOK_TIMEOUT=18,ENDING_MOVIE=19,LEVEL3_ENTRY=20,WORLD_SELECT=21;
CookingModel cooking=new CookingModel();
PreparedLayout preparedLayout=new PreparedLayout();
boolean kitchenPaused=false,fifoDebug=false;
int kitchenPage=0,tutorialPage=0;
boolean tutorialPractice=false,tutorialDragging=false,tutorialReplay=false;
String kitchenHeld="";
float kitchenGrabX,kitchenGrabY,kitchenTravel=0;
float kitchenOffsetX=-56,kitchenOffsetY=-61,kitchenHeldWidth=112,kitchenHeldHeight=112;
String expectedKitchenSource="";
final String[] kitchenTools={"board","knife","pan","pot","bowl","plate","spoon","fork","strainer","brush","tray"};
final float[] kitchenServingArea={803,625,145,79},kitchenBowlArea={717,625,89,80},kitchenStrainerArea={802,625,145,79},kitchenTrayArea={502,625,210,79},kitchenPrepArea={485,620,235,84};
boolean level2Unlocked(){return model.completedCount()==5;}
void openCookingSelection(){if(!level2Unlocked())return;kitchenHeld="";kitchenPaused=false;screen=COOK_SELECT;}
void startCooking(int dish){
  if(!level2Unlocked()||!cooking.startDish(dish))return;
  clearKitchenInput();particles.clear();kitchenPops.clear();
  kitchenHeld="";kitchenPaused=false;kitchenPage=0;expectedKitchenSource="";preparedLayout.clear();newCookingReward=false;kitchenVisibleStage=0;kitchenStorage=-1;kitchenNote=false;kitchenStove=false;
  initKitchenAssets();
  if(!cooking.tutorialSeen){tutorialPage=0;tutorialPractice=false;tutorialReplay=false;beginKitchenLoading(COOK_TUTORIAL);}
  else beginKitchenLoading(COOK_GAME);
  syncKitchenSource();lastTick=millis();
}
void finishKitchenTutorial(){
  cooking.tutorialSeen=true;tutorialDragging=false;kitchenHeld="";kitchenStorage=-1;kitchenNote=false;kitchenStove=false;screen=COOK_GAME;
  cooking.begin();lastTick=millis();saveProgress();
}
void syncKitchenSource(){
  CookingModel.Action a=cooking.action();String current=a==null?"":a.source;
  if(current.equals(expectedKitchenSource))return;
  expectedKitchenSource=current;
}
float[] kitchenTarget(String id){
  updateKitchenSceneGeometry();
  if((id.equals("pot")||id.equals("pan"))&&"sink".equals(cooking.equipment.get(id)))return kitchenSinkRect;
  if(id.equals("sink"))return kitchenSinkRect;
  if(id.equals("stove")||id.equals("pan")||id.equals("pot"))return kitchenStoveRect;
  if(id.equals("serve")||id.equals("plate"))return kitchenServingArea;
  if(id.equals("bowl"))return kitchenBowlArea;
  if(id.equals("strainer"))return kitchenStrainerArea;
  if(id.equals("tray")||id.equals("wrapper")||id.equals("pastry"))return kitchenTrayArea;
  return kitchenPrepArea;
}
void drawKitchenScreen(){
  if(screen==COOK_LOADING)drawKitchenLoading();else if(screen==WORLD_SELECT)drawWorldSelect();else if(screen==COOK_SELECT)drawCookingSelect();
  else if(screen==COOK_TUTORIAL)drawKitchenTutorial();else if(screen==COOK_GAME)drawKitchenGame();
  else if(screen==COOK_SUCCESS)drawCookingSuccess();else if(screen==COOK_TIMEOUT)drawCookingTimeout();
  else if(screen==ENDING_MOVIE)drawEndingMovie();else if(screen==LEVEL3_ENTRY)drawLevel3Entry();
}
void drawWorldSelect(){
  sceneBackground(bg,160);title("YOUR NEIGHBORHOOD",640,85,32,CREAM);
  for(int i=0;i<3;i++){
    float x=85+i*400;
    if(i==0)drawWorldPreview(i,x+90,213,130,172);
    else drawWorldPreview(i,x+48,230,215,145);
    title("LEVEL "+(i+1),x+155,414,25,CREAM);
    fittedLabel(i==0?"Find the ingredients":i==1?"Cooking Time":"Full Course Meal",x+155,456,18,280,CREAM);
    drawLevelRating(i,x+155,546);
    button("PLAY",x+40,480,230,39,worldLevelAvailable(i));
    if(worldLevelAvailable(i))storyButton(x+30,580,250,38);
  }
  button("MAIN MENU",35,652,220,44,true);
}
// PLAY shows a level's story only the first time; WATCH STORY replays it on request.
void openWorld(int level){
  if(level==0){
    if(!introSeen){introSeen=true;saveProgress();startCutscene(LEVEL_SELECT);return;}
    finishAvatarDrag();paused=false;showHelp=false;resetPaws();screen=LEVEL_SELECT;return;
  }
  if(!endingSeen[level]){startEndingMovie(level);return;}
  if(level==1)openCookingSelection();else enterMeal();
}
// Ghost pill with a play glyph, quieter than PLAY so the main action stays obvious.
void storyButton(float x,float y,float w,float h){
  boolean over=hit(x,y,w,h);if(over)wantHandCursor();
  pushStyle();stroke(over?GOLD:color(255,243,212,150));strokeWeight(2);fill(over?color(29,44,51,235):color(29,44,51,170));rect(x,y,w,h,h/2);
  noStroke();fill(over?GOLD:CREAM);float gx=x+28,gy=y+h/2;triangle(gx-6,gy-8,gx-6,gy+8,gx+8,gy);popStyle();
  fittedLabel("WATCH STORY",x+w/2+12,y+h/2,16,w-64,over?GOLD:CREAM);
}
void drawCookingSelect(){
  kitchenBackdrop(0);pushStyle();noStroke();fill(255,155);rect(0,0,GAME_WIDTH,GAME_HEIGHT);
  stroke(INK);strokeWeight(4);fill(0xfffbd522);rect(410,24,460,65);popStyle();
  title("LEVEL 2: COOKING TIME",640,57,30,INK);
  for(int i=0;i<5;i++){
    float x=i<3?155+i*340:325+(i-3)*340,y=i<3?155:395;
    boolean unlocked=cooking.unlocked(i);
    pushStyle();if(!unlocked)tint(140);containImage(kitchenImage(dishArtIds[i]),x+30,y+4,230,140);noTint();popStyle();
    fittedLabel(CookingModel.DISHES[i],x+145,y+156,21,270,INK);
    if(unlocked){if(hit(x,y,290,210)||!cooking.completed[i])drawDishPlay(x+111,y+50,68);if(cooking.completed[i])for(int s=0;s<cooking.bestStars[i];s++)containImage(starImg,x+93+s*36,y+180,32,30);}
    else containImage(lockImg,x+121,y+49,48,61);
  }
  button("LEVELS",32,658,200,42,true);
}
void drawKitchenObject(String id,float x,float y,float w,float h){
  if(id.equals("bowl")){
    pushStyle();stroke(INK);strokeWeight(3);fill(0xffc8c3a8);arc(x+w/2,y+h*.32,w,h*1.2,0,PI,CHORD);fill(CREAM);ellipse(x+w/2,y+h*.32,w,h*.35);popStyle();
  }else containImage(kitchenImage(id),x,y,w,h);
}
String kitchenActionText(CookingModel.Action a){
  if(a==null)return "";
  if(a.mode==CookingModel.Mode.HEAT)return tr(cooking.heating?"Cooking on the stove. Wait for the burner to finish.":"Click the stove, then press its power button.");
  String item=preparedName(a.source),target=kitchenName(a.target);
  if(a.source.equals("knife"))return cooking.choppingByHand()?phrase("Click the board to chop: {0} / {1}",cooking.chopStrokes,CookingModel.CHOP_STROKES):phrase("Drag {0} to {1}, then click to chop.",item,target);
  return phrase(a.mode==CookingModel.Mode.GESTURE?"Drag {0} to {1} once, then wait.":"Drag {0} to {1}.",item,target);
}
void drawKitchenTargetLabel(String id,float[] target){
  float x=target[0]+target[2]/2,y=target[1]-18,w=min(290,target[2]+60);
  pushStyle();noStroke();fill(INK,230);rect(x-w/2,y-16,w,32,3);
  fittedLabel(kitchenName(id),x,y,18,w-16,CREAM);popStyle();
}
void drawKitchenGame(){
  kitchenBackdrop(12);syncKitchenSource();drawKitchenCounter();
  pushStyle();stroke(INK);strokeWeight(2);fill(0xffe8dcc7,248);rect(465,18,545,72,3);noStroke();fill(GOLD);rect(465,85,545,5);popStyle();
  pushStyle();textFont(headingFont);fittedLabel("LEVEL 2  /  "+CookingModel.DISHES[max(0,cooking.dish)],737,42,26,510,INK);popStyle();
  fittedLabel(cooking.front()==null?"":cooking.front().name,737,70,19,510,0xff43512c);
  int seconds=(cooking.remainingMs+999)/1000;menuPanel(1054,18,206,66);
  boolean urgent=cooking.searching&&!cooking.failed&&!kitchenPaused&&seconds<=10&&seconds>0;
  if(urgent&&liveFrame()&&seconds!=lastTickSecond){lastTickSecond=seconds;playSfx(SFX_TICK,seconds<=5?1:0);}
  if(!urgent&&screen==COOK_GAME)lastTickSecond=-1;
  float beat=urgent&&liveFrame()?pow((cooking.remainingMs%1000)/1000.0,5):0;
  pushMatrix();translate(1157,48);scale(1+.1*beat);
  pushStyle();textFont(headingFont);fittedLabel(nf(seconds/60,2)+":"+nf(seconds%60,2),0,0,34,190,cooking.remainingMs<60000?0xffff8070:CREAM);popStyle();popMatrix();
  drawKitchenStations();
  button("PAUSE",20,551,124,44,true);button("HELP",152,551,124,44,true);button("MAIN MENU",20,605,256,42,true);
  drawKitchenStoveHeat();drawKitchenWork();drawKitchenGesture();drawKitchenHeatProgress();
  CookingModel.Action a=cooking.action();
  if(a!=null){
    float[] target=kitchenTarget(a.target);
    float glow=liveFrame()?.5+.5*sin(millis()*.008):1;
    boolean rejected=liveFrame()&&millis()-kitchenRejectAt<420;
    pushStyle();noFill();stroke(rejected?0xffda6555:GOLD,rejected?255:170+85*glow);strokeWeight(rejected?5:3+1.5*glow);rect(target[0],target[1],target[2],target[3],7);popStyle();
    pushStyle();stroke(INK);strokeWeight(2);fill(0xffe8dcc7,248);rect(465,98,545,94,3);popStyle();
    String instruction=kitchenActionText(a);
    float instructionSize=wrappedLines(instruction,20,505).size()<=2?20:18;
    wrappedLabel(instruction,485,107,505,instructionSize,instructionSize+4,INK);
    fittedLabel(a.mode==CookingModel.Mode.GESTURE?(cooking.choppingByHand()?"CHOP! Click or press Space.":cooking.gesturing?kitchenGestureLabel(a):a.source.equals("knife")?"Drag the knife to the board.":"Drag once, then wait."):a.mode==CookingModel.Mode.HEAT?(cooking.heating?"COOKING...":"Open the stove"):"Click and hold. Drag to the gold outline.",737,174,17,510,0xff43512c);
    if(a.mode==CookingModel.Mode.HEAT&&cooking.heating){
      pushStyle();noStroke();for(int i=0;i<5;i++){fill(CREAM,110*vfxAmount);float y=425-(millis()*.03+i*22)%80;ellipse(341+i*23,y,6,13);}popStyle();
    }
  }
  if(cooking.dish==2&&cooking.dequeued.size()>=2){
    pushStyle();noStroke();fill(0xffe8dcc7,245);rect(465,202,545,43,3);
    fittedLabel(phrase("LUMPIA WRAPPED: {0} / 3",cooking.wrappedLumpia()),737,223,21,510,INK);popStyle();
  }
  if(cooking.gesturing){
    CookingModel.Action active=cooking.action();pushStyle();noStroke();fill(0xff8b9d83);
    rect(477,188,510*cooking.gestureElapsed/(float)active.duration,4,1);popStyle();
  }
  drawPreparedShelf();
  if(a!=null&&!(cooking.panHotOil&&a.target.equals("pan")))drawKitchenTargetLabel(a.target,kitchenTarget(a.target));
  if(!kitchenHeld.isEmpty())drawKitchenHeld();else if(!cooking.gesturing)drawKitchenRightHand(922,590);
  if(fifoDebug)drawFifoDebug();
  if(kitchenNote)drawKitchenNote();
  if(kitchenStorage>=0){drawKitchenStorage();drawKitchenRightHand(constrain(mouseX,330,980),constrain(mouseY,185,605));}
  if(kitchenStove)drawKitchenStove();
  if(kitchenPaused)drawKitchenPause();
}
float[] kitchenEquipmentBounds(String id){
  String location=cooking.equipment.get(id);float[] t=kitchenTarget(location==null?"prep":location.equals("prep")?id:location);
  if("stove".equals(location)&&(id.equals("pan")||id.equals("pot")))return new float[]{t[0]+(t[2]-168)/2,t[1]-14,168,94};
  if(id.equals("board"))return new float[]{t[0],t[1]+17,t[2],67};
  if(id.equals("knife"))return new float[]{t[0]+t[2]-45,t[1]-4,45,80};
  if(id.equals("brush")||id.equals("fork"))return new float[]{t[0]+t[2]-43,t[1]-6,36,73};
  return new float[]{t[0]+8,t[1]-10,min(t[2]-12,157),min(t[3]+15,112)};
}
void drawKitchenWork(){
  // All coordinates use the same window space as the aspect-preserving backdrop.
  for(Map.Entry<String,String> e:cooking.equipment.entrySet()){
    if(e.getKey().equals("tray")&&kitchenGestureFood().equals("rolled_lumpia"))continue;
    if(e.getKey().equals(kitchenHeld)||(cooking.gesturing&&e.getKey().equals(expectedKitchenSource)))continue;
    float[] b=kitchenEquipmentBounds(e.getKey());
    pushStyle();noStroke();fill(INK,55);ellipse(b[0]+b[2]/2,b[1]+b[3]-4,b[2]*.85,12);popStyle();
    drawKitchenObject(e.getKey(),b[0],b[1],b[2],b[3]);
    if(e.getKey().equals(expectedKitchenSource)){pushStyle();noFill();stroke(GOLD);strokeWeight(2);rect(b[0]-3,b[1]-3,b[2]+6,b[3]+6,6);popStyle();}
    if(cooking.contents.containsKey(e.getKey()))drawCookwareContents(e.getKey(),b);
    if(cooking.panHotOil&&e.getKey().equals("pan")&&(cooking.action()==null||!cooking.action().target.equals("stove"))){
      pushStyle();noStroke();fill(INK,235);rect(b[0]-22,b[1]-34,b[2]+44,28,8);
      fittedLabel("Hot oil",b[0]+b[2]/2,b[1]-20,18,b[2]+32,CREAM);popStyle();
    }
  }
  for(Map.Entry<String,String> e:cooking.work.entrySet()){
    if(e.getValue().equals(kitchenHeld)||CookingModel.isContainer(e.getKey()))continue;
    if(!kitchenGestureFood().isEmpty()&&e.getKey().equals(cooking.action().target))continue;
    float[] t=kitchenTarget(e.getKey());drawKitchenObject(e.getValue(),t[0]+t[2]/2-51,t[1]-4,102,85);
  }
}
float[] preparedBounds(String id){preparedLayout.sync(cooking.prepared);return preparedLayout.bounds(id);}
void drawPreparedShelf(){
  preparedLayout.sync(cooking.prepared);if(cooking.prepared.isEmpty())return;
  pushStyle();noStroke();fill(0xff606c38,100);rect(294,607,654,10,4);
  fill(0xffb08b6e);rect(294,555,654,55,18);popStyle();
  String labelId="";float labelCenter=640;boolean labelHovered=false;
  for(String id:cooking.prepared){
    if(id.equals(kitchenGestureFood()))continue;
    float[] b=preparedLayout.bounds(id);boolean active=id.equals(expectedKitchenSource),hover=hit(b[0],b[1],b[2],b[3]);
    pushStyle();noStroke();fill(0xffe8dcc7);rect(b[0]+1,b[1]+7,b[2]-2,b[3]-5,16);
    if(active||hover){noFill();stroke(active?0xffc08e3a:0xff8b9d83);strokeWeight(2);rect(b[0]+1,b[1]+7,b[2]-2,b[3]-5,16);}
    if(!id.equals(kitchenHeld)){fill(0xff606c38,40);noStroke();ellipse(b[0]+38,b[1]+53,60,8);drawKitchenObject(id,b[0]+3,b[1]+1,b[2]-6,b[3]-3);}
    popStyle();
    if(hover||active&&!labelHovered){labelId=id;labelCenter=b[0]+38;labelHovered=hover;}
  }
  if(!labelId.isEmpty()){
    pushStyle();textFont(paperFonts[language]);String name=preparedName(labelId);
    float x=constrain(labelCenter-130,294,688),h=wrappedLines(name,16,240).size()*19+12;
    noStroke();fill(0xffe8dcc7);rect(x,546-h,260,h,12);
    wrappedLabel(name,x+10,552-h,240,16,19,INK);popStyle();
  }
}
void drawCookwareContents(String id,float[] b){
  // Contained food is represented by the surface of a mixture, never by a bottle or can.
  pushStyle();noStroke();fill(cooking.panHotOil&&id.equals("pan")?0xffe5b443:0xffb77735,220);
  float surface=id.equals("pot")?.12:id.equals("bowl")?.32:.38;
  float depth=id.equals("pot")?.06:.14;
  ellipse(b[0]+b[2]*.5,b[1]+b[3]*surface,b[2]*.48,b[3]*depth);
  int count=cooking.panHotOil&&id.equals("pan")?max(0,min(8,cooking.contents.get(id)-1)):min(8,cooking.contents.get(id));
  if(cooking.panHotOil&&id.equals("pan")&&count>0)containImage(kitchenImage("frying_chicken"),b[0]+b[2]*.25,b[1]+b[3]*.2,b[2]*.5,b[3]*.35);
  else for(int i=0;i<count;i++){fill(i%2==0?0xffc66b3d:0xff8b9d83);ellipse(b[0]+b[2]*(.36+(i%4)*.09),b[1]+b[3]*(surface-.01+(i/4)*depth*.2),5,3);}
  popStyle();
}
void drawKitchenHeld(){
  CookingModel.Action a=cooking.action();boolean over=false;
  if(a!=null){float[] b=kitchenTarget(a.target);over=a.source.equals(kitchenHeld)&&hit(b[0],b[1],b[2],b[3]);}
  float x=mouseX+kitchenOffsetX,y=mouseY+kitchenOffsetY;
  pushStyle();noStroke();fill(INK,55);ellipse(x+kitchenHeldWidth/2,y+kitchenHeldHeight-4,kitchenHeldWidth*.75,14);popStyle();
  drawKitchenHeldPaw(x+kitchenHeldWidth/2,y+kitchenHeldHeight/2,kitchenImage(kitchenHeld),kitchenHeldWidth,kitchenHeldHeight,false);
  drawKitchenObject(kitchenHeld,x,y,kitchenHeldWidth,kitchenHeldHeight);
  drawKitchenHeldPaw(x+kitchenHeldWidth/2,y+kitchenHeldHeight/2,kitchenImage(kitchenHeld),kitchenHeldWidth,kitchenHeldHeight,true);
}
void drawKitchenCounter(){
  // Extend the foreground worktop under the preparation trays, with a perspective edge.
  pushStyle();noStroke();fill(0xff606c38,70);quad(277,617,965,617,1005,720,237,720);
  fill(0xffb08b6e);quad(286,615,954,615,994,712,246,712);
  stroke(0xffd4b895,100);strokeWeight(1);
  for(int i=0;i<7;i++){float y=626+i*12;line(286-(y-615)*.4,y,954+(y-615)*.4,y);}
  noStroke();fill(0xff806047);quad(246,712,994,712,994,720,246,720);popStyle();
}
void drawFifoDebug(){
  menuPanel(300,176,646,195);fittedLabel("FIFO DEBUG — Queue.offer / peek / poll",623,195,18,620,GOLD);
  fittedLabel(CookingModel.DISHES[cooking.dish]+" | remaining: "+cooking.cookingQueue.size(),623,225,15,620,CREAM);
  int row=0;for(CookingModel.CookingStep step:cooking.cookingQueue)fittedLabel((row==0?"FRONT: ":"")+step.name,623,249+row++*18,12,620,CREAM);
  fittedLabel("Last poll: "+cooking.lastDequeued,623,357,12,620,GOLD);
}
void drawKitchenPause(){
  pauseCard(430,150,420,515);
  title("TAKE A PAWS",640,210,42,CREAM);
  pauseTextButton("RESUME",475,264,330,47,true);pauseTextButton("RETRY DISH",475,333,330,47,true);pauseTextButton("MAIN MENU",475,402,330,47,true);pauseTextButton("TUTORIAL",475,471,330,47,true);
  label("The countdown is paused.",640,559,21,MUTED);
  drawStageSensitivity(450,601);
  endPopIn();
}
String[] tutorialTitles={"Welcome to your kitchen","Click and drag","Follow the recipe","First step, then the next","Five minutes per dish"};
String[] tutorialBodies={"Open the cupboard, drawers, or fridge to take an item.","Open the cupboard. Drag the chopping board to the gold work area.","Click the paper to read your recipe. Follow the highlighted action.","Finish the first cooking stage before the next one becomes available.","The timer begins after this tutorial. Pause whenever you need a break."};
void drawKitchenTutorial(){
  kitchenBackdrop(35);drawKitchenCounter();drawKitchenStations();
  if(tutorialPage==1&&kitchenStorage>=0)drawKitchenStorage();
  if(tutorialPage==2||tutorialPage==3)drawKitchenNote();
  if(tutorialPage==4){menuPanel(1054,110,206,66);title("05:00",1157,140,30,CREAM);}
  float[] focus=tutorialPage==0?kitchenStationBounds(0):tutorialPage==1?(kitchenStorage==1?kitchenStorageCard(0):kitchenStationBounds(1)):tutorialPage==4?new float[]{1054,110,206,66}:new float[]{1150,99,100,126};
  pushStyle();noFill();stroke(GOLD);strokeWeight(3);
  if(tutorialPage==0)drawKitchenStationOutline(0);else if(tutorialPage==1&&kitchenStorage<0)drawKitchenStationOutline(1);
  else rect(focus[0],focus[1],focus[2],focus[3],3);popStyle();
  pushStyle();stroke(INK);strokeWeight(2);fill(0xffe8dcc7);rect(15,5,1250,88,3);popStyle();
  title(tutorialTitles[tutorialPage],640,27,29,INK);fittedLabel(tutorialBodies[tutorialPage],640,64,21,1200,INK);
  if(tutorialPage==1){
    float[] target=kitchenTarget("prep");pushStyle();noFill();stroke(GOLD);strokeWeight(3);rect(target[0],target[1],target[2],target[3],12);popStyle();
    if(tutorialDragging){drawKitchenHeldPaw(mouseX,mouseY,kitchenImage("board"),180,58,false);drawKitchenObject("board",mouseX-90,mouseY-28,180,58);drawKitchenHeldPaw(mouseX,mouseY,kitchenImage("board"),180,58,true);}
    else drawKitchenRightHand(kitchenStorage>=0?constrain(mouseX,330,980):922,kitchenStorage>=0?constrain(mouseY,185,605):590);
    if(tutorialPractice){drawKitchenObject("board",target[0],target[1],target[2],target[3]);fittedLabel("Well done!",640,590,22,360,CREAM);}
  }else drawKitchenRightHand(922,590);
  button("SKIP",36,656,200,44,true);
  if(tutorialPage==1&&!tutorialPractice)button("SKIP PRACTICE",790,656,205,44,true);
  button(tutorialPage==4?"START COOKING":"NEXT",1020,656,224,44,tutorialPage!=1||tutorialPractice);
  label((tutorialPage+1)+" / 5",640,680,21,CREAM);

}
int kitchenRejectAt=-99999;
void drawCookingSuccess(){
  kitchenBackdrop(0);float age=resultAge(),fade=easeOutCubic(age/300.0);
  pushStyle();noStroke();fill(INK,185*fade);rect(0,0,GAME_WIDTH,GAME_HEIGHT);popStyle();boolean all=cooking.progressMask()==31;
  drawVictoryRays(640,200,24*fade);
  float drop=liveFrame()?(1-easeOutBack(min(1,age/420.0)))*-120:0;
  pushMatrix();translate(0,drop);victorySign(all?"LEVEL 2 COMPLETE!":"DISH COMPLETE!",CookingModel.DISHES[cooking.dish]);popMatrix();
  // The finished dish presents itself on a plate-shaped spotlight.
  float dishPop=liveFrame()?easeOutBack(constrain((age-150)/420.0,0,1)):1,bob=liveFrame()?sin(millis()*.003)*4*vfxAmount:0;
  pushStyle();noStroke();fill(GOLD,40);ellipse(215,450,300,70);popStyle();
  pushMatrix();translate(215,372+bob);scale(dishPop);containImage(kitchenImage(dishArtIds[cooking.dish]),-140,-105,280,210);popMatrix();
  drawResultStars(cooking.lastStars,new float[]{535,640,745},new float[]{365,352,365},92);
  drawCookingRewards();
  victoryButton(all?"NEXT LEVEL":"NEXT DISH",458,521,364,48,true);
  victoryButton("RETRY DISH",360,584,170,42,true);victoryButton("DISHES",555,584,170,42,true);victoryButton("MAIN MENU",750,584,170,42,true);
}

void drawCookingTimeout(){
  kitchenBackdrop(155);float t=liveFrame()?easeOutBack(min(1,resultAge()/360.0)):1;
  pushMatrix();translate(640,352);scale(lerp(.9,1,t));translate(-640,-352);
  pushStyle();noStroke();fill(0,90);rect(382,179,530,362,10);popStyle();
  panel(375,171,530,362);pushStyle();noStroke();fill(0xffda6555);rect(378,174,524,6,3);popStyle();
  title("TIME'S UP!",640,229,38,INK);
  label("A fresh attempt gives you five minutes.",640,303,21,INK);
  button("RETRY DISH",467,359,346,48,true);button("MAIN MENU",467,433,346,48,true);
  popMatrix();
}
boolean kitchenMousePressed(){
  if(screen==COOK_LOADING){if(kitchenLoadingCanExit()&&hit(32,658,200,42))openWorldSelection();return true;}
  if(screen==ENDING_MOVIE){if(hit(1020,660,220,43))finishEndingMovie();return true;}
  if(screen==WORLD_SELECT){for(int i=0;i<3;i++)if(hit(85+i*400,175,310,360)){
    if(!worldLevelAvailable(i)){notifyPlayer(tr(i==1?"Complete all five Level 1 searches first.":"Complete all five Level 2 dishes first."));return true;}
    openWorld(i);return true;
  }
  for(int i=0;i<3;i++)if(worldLevelAvailable(i)&&hit(115+i*400,580,250,38)){if(i==0)startCutscene();else startEndingMovie(i);return true;}
  if(hit(35,652,220,44))goMenu();return true;}
  if(screen==LEVEL3_ENTRY)return mealMousePressed();
  if(screen==COOK_SELECT){
    if(hit(32,658,200,42)){openWorldSelection();return true;}
    for(int i=0;i<5;i++){float x=i<3?155+i*340:325+(i-3)*340,y=i<3?155:395;if(hit(x,y,290,210))startCooking(i);}return true;
  }
  if(screen==COOK_TUTORIAL){
    if(hit(36,656,200,44)){finishKitchenTutorial();kitchenStorage=-1;return true;}
    if(tutorialPage==1&&!tutorialPractice&&hit(790,656,205,44)){kitchenStorage=-1;tutorialDragging=false;kitchenHeld="";tutorialPage++;return true;}
    if(hit(1020,656,224,44)&&(tutorialPage!=1||tutorialPractice)){kitchenStorage=-1;if(tutorialPage==4)finishKitchenTutorial();else tutorialPage++;return true;}
    if(tutorialPage==1&&!tutorialPractice){
      if(kitchenStorage==1){
        float[] b=kitchenStorageCard(0);
        if(hit(b[0],b[1],b[2],b[3])){tutorialDragging=true;kitchenStorage=-1;kitchenGrabX=mouseX;kitchenGrabY=mouseY;}
        else if(hit(1005,116,155,44))kitchenStorage=-1;
      }else{float[] b=kitchenStationBounds(1);if(kitchenStationHit(1,mouseX,mouseY))openKitchenStorage(1);}
    }
    return true;
  }
  if(screen==COOK_SUCCESS){
    if(hit(458,521,364,48)){if(cooking.progressMask()==31)startEndingMovie(2);else startCooking(cooking.dish+1);}
    else if(hit(360,584,170,42))startCooking(cooking.dish);
    else if(hit(555,584,170,42))openCookingSelection();else if(hit(750,584,170,42))goMenu();return true;
  }
  if(screen==COOK_TIMEOUT){if(hit(467,359,346,48))startCooking(cooking.dish);else if(hit(467,433,346,48))goMenu();return true;}
  if(screen!=COOK_GAME)return false;
  if(kitchenPaused){if(stageSensitivityMouse(450,601))return true;if(hit(475,264,330,47)){kitchenPaused=false;lastTick=millis();}else if(hit(475,333,330,47))startCooking(cooking.dish);else if(hit(475,402,330,47))goMenu();else if(hit(475,471,330,47)){kitchenPaused=false;tutorialReplay=true;tutorialPage=0;tutorialPractice=false;screen=COOK_TUTORIAL;}return true;}
  if((kitchenStorage>=0||kitchenNote||kitchenStove)&&kitchenSpatialMouse())return true;
  if(hit(20,551,124,44)){kitchenHeld="";kitchenPaused=true;return true;}
  if(hit(152,551,124,44)){kitchenHeld="";tutorialReplay=true;tutorialPage=0;tutorialPractice=false;screen=COOK_TUTORIAL;return true;}
  if(hit(20,605,256,42)){goMenu();return true;}
  CookingModel.Action active=cooking.action();
  // The burner is lit inside the stove close-up only; clicking the stove opens it.
  if(active!=null&&active.mode==CookingModel.Mode.HEAT){
    float[] stove=kitchenTarget("stove");if(sensitiveHit(stove[0],stove[1],stove[2],stove[3]+30)){openKitchenStove();return true;}
  }
  if(cooking.choppingByHand()){
    float[] area=kitchenChopArea();
    if(sensitiveHit(area[0],area[1],area[2],area[3]))kitchenChop();
    else notifyPlayer("Click the chopping board to chop.");
    return true;
  }
  if(cooking.gesturing)return true;
  // Prepared trays are above the tool surfaces and take pointer priority.
  preparedLayout.sync(cooking.prepared);
  for(String id:cooking.prepared){if(id.equals(kitchenGestureFood()))continue;float[] b=preparedLayout.bounds(id);if(sensitiveHit(b[0],b[1],b[2],b[3])){grabKitchenObject(id);return true;}}
  // Pick tools up where they were placed; no trip back to storage for each chop.
  CookingModel.Action expected=cooking.action();
  if(expected!=null&&cooking.equipment.containsKey(expected.source)){
    float[] b=kitchenEquipmentBounds(expected.source);
    if(sensitiveHit(b[0],b[1],b[2],b[3])){grabKitchenObject(expected.source);return true;}
  }
  for(String tool:cooking.equipment.keySet()){
    float[] b=kitchenEquipmentBounds(tool);
    if(sensitiveHit(b[0],b[1],b[2],b[3])&&!tool.equals("board")){grabKitchenObject(tool);return true;}
  }

  kitchenSpatialMouse();
  return true;
}
void grabKitchenObject(String id){
  if(cooking.gesturing||!cooking.available(id)||!kitchenHeld.isEmpty())return;
  float[] origin=null;
  if(kitchenStorage>=0){
    ArrayList<String> items=kitchenStorageItems();int index=items.indexOf(id);
    if(index>=0){float[] b=kitchenStorageCard(index%6);origin=new float[]{b[0]+22,b[1]+15,b[2]-44,111};}
  }else if(cooking.prepared.contains(id)){
    float[] b=preparedBounds(id);origin=new float[]{b[0]+3,b[1]+1,b[2]-6,b[3]-3};
  }else if(cooking.equipment.containsKey(id))origin=kitchenEquipmentBounds(id);
  if(origin==null)origin=new float[]{mouseX-56,mouseY-61,112,112};
  kitchenOffsetX=origin[0]-mouseX;kitchenOffsetY=origin[1]-mouseY;kitchenHeldWidth=origin[2];kitchenHeldHeight=origin[3];
  kitchenStorage=-1;kitchenHeld=id;kitchenGrabX=mouseX;kitchenGrabY=mouseY;kitchenTravel=0;
  playSfx(SFX_PICKUP,(int)random(-2,3));
}
void kitchenMouseDragged(){
  if(screen==COOK_GAME&&!kitchenPaused&&!kitchenHeld.isEmpty())kitchenTravel=max(kitchenTravel,dist(mouseX,mouseY,kitchenGrabX,kitchenGrabY));
}
void kitchenMouseReleased(){
  if(screen==COOK_TUTORIAL&&tutorialDragging){
    tutorialDragging=false;float[] t=kitchenTarget("prep");if(sensitiveHit(t[0],t[1],t[2],t[3])&&dist(mouseX,mouseY,kitchenGrabX,kitchenGrabY)>30)tutorialPractice=true;return;
  }
  if(screen!=COOK_GAME||kitchenPaused||kitchenHeld.isEmpty())return;
  kitchenTravel=max(kitchenTravel,dist(mouseX,mouseY,kitchenGrabX,kitchenGrabY));
  int now=millis();cooking.tick(max(0,now-lastTick),false);lastTick=now;
  CookingModel.Action a=cooking.action();boolean accepted=false;
  if(a!=null&&!cooking.failed){float[] t=kitchenTarget(a.target);
    if(kitchenTravel>12&&sensitiveHit(t[0],t[1],t[2],t[3]))accepted=cooking.perform(kitchenHeld,a.target,kitchenTravel>12);
  }
  if(accepted){
    if(a.mode!=CookingModel.Mode.GESTURE)kitchenDropPop(kitchenHeld,mouseX,mouseY);burst(mouseX,mouseY,12,GOLD);playCookingSound(a.mode==CookingModel.Mode.GESTURE);syncKitchenSource();
    float[] t=kitchenTarget(a.target);ringPulse(t[0]+t[2]/2,t[1]+t[3]/2,max(t[2],t[3])*.6,GOLD);playSfx(SFX_DROP,0);addShake(.06);
  }
  else if(kitchenTravel>12){
    // Say what went wrong: the right item off target, or an item that is not needed yet.
    boolean rightItem=a!=null&&a.source.equals(kitchenHeld);
    nextToastTone=1;notifyPlayer(rightItem?"Almost! Drop it on the gold outline.":"Not that one yet. Follow the highlighted cooking action.");kitchenRejectAt=millis();playSfx(SFX_WRONG,0);addShake(.18);}
  kitchenHeld="";updateCookingState();
}
void updateCookingState(){
  settleKitchenStove();
  if(cooking.failed){kitchenHeld="";screen=COOK_TIMEOUT;}
  else if(cooking.complete()&&screen!=COOK_SUCCESS){kitchenHeld="";screen=COOK_SUCCESS;grantCookingReward();playMeow();burst(640,360,70,GOLD);starsAnnounced=0;hitstop(110);addShake(.3);flash(0xffffffff,.3);confetti(640,170,70,360);playSfx(SFX_WIN,0);saveProgress();}
  else if(screen==COOK_GAME&&cooking.dequeued.size()>kitchenVisibleStage){
    kitchenVisibleStage=cooking.dequeued.size();beginKitchenLoading(COOK_GAME);
  }
}
