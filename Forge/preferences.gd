extends SceneTree
## Two independent launches through verify.py under a disposable XDG tree.
## No testing flag in the player: exercise the actual startup and write paths.
var failures:=0
var checks:=0
func _init():run.call_deferred()
func check(ok:bool,k:String):
    checks+=1
    if not ok:failures+=1;print('FAIL ',k)

func run():
    var target:=OS.get_environment('XDG_DATA_HOME')
    if OS.get_environment('ASHBELL_SAVE_QA')!='1' or not 'ashbell-test-' in target or not OS.get_user_data_dir().begins_with(target+'/'):
        print('Use Forge/verify.py');quit(5);return
    var cold:bool='reload' in OS.get_cmdline_user_args()
    var config:=ConfigFile.new()
    var g=load('res://valley.tscn').instantiate()
    if not cold:
        config.set_value('view','edition',6)
        config.set_value('view','mouse',.0031)
        config.set_value('view','coarse',true)
        config.set_value('view','swift',true)
        config.set_value('mix','music',.34)
        config.set_value('play','gentle',true)
        check(config.save(g.SETTINGS)==OK,'pre-studio settings file')
    root.add_child(g);g.set_process(false)
    check(is_equal_approx(g.sensitivity,.0031) and is_equal_approx(g.sound.music_level,.34) and g.gentle,'old player choices')
    var profile=g.atelier
    check(not g.scout.flying and not g.scout.warp and not g.scout.reveal and g.scout.speed==12,'session tools reset')
    if cold:
        check(not g.swift and not g.coarse and g.plate.size==Vector2i(576,324),'pixel budget')
        check(profile.style==1 and g.land.press==1 and g.land.atmosphere.get_shader_parameter('press')==1 and g.folio.get_shader_parameter('press')==1,'world, sky and output initialized')
        for i in 4:
            for j in 7:check(profile.values[i][j]==profile.FACTORY[i][j]+1,'custom value %d.%d'%[i,j])
    else:
        check(g.swift and g.coarse and g.plate.size==Vector2i(384,216),'old pixel budget')
        check(profile.style==0 and profile.values==profile.FACTORY,'default renderer')
        g.command('settings');g.command('pixels');g.command('debug')
        for i in 4:
            g.command('d:style:'+str(i))
            for j in 7:g.command('d:plus:'+str(j))
        g.command('d:style:1');g.command('d:world');g.command('d:reveal');g.command('d:warp');g.command('d:plus:7')
        g.command('d:done')
        check(g.mode=='title' and g.scout.reveal and g.scout.warp and g.scout.speed==13,'current session')
        config.clear();check(config.load(g.SETTINGS)==OK and config.get_section_keys('atelier').size()==5,'file contains style and four rows')
    print('Studio preferences: ',checks-failures,' / ',checks,'  errors: ',failures)
    g.sound.shutdown();g.free();quit(1 if failures else 0)
